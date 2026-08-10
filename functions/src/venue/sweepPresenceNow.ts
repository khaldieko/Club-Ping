// ─────────────────────────────────────────────────────────────────────────────
//  sweepPresenceNow — callable CF
//
//  Runs the same eviction logic as venuePresenceSweeper on demand.
//  Useful in the emulator where scheduled functions don't auto-execute,
//  and in testing to quickly clean up stale presence docs.
//
//  Input:  none  (operates on all venues)
//  Output: { evicted: number, venuesFixed: number }
//
//  Any signed-in user can call this. The only effect is deleting presence
//  docs that are already overdue for eviction — no privilege escalation possible.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";

const OUTSIDE_GRACE_MS    = 10 * 60 * 1000; // 10 min outside radius
const HEARTBEAT_TIMEOUT_MS = 15 * 60 * 1000; // 15 min no heartbeat (crash/force-quit)

export const sweepPresenceNow = onCall(async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }

  const db = getFirestore();
  const now = Date.now();
  const outsideCutoff   = new Date(now - OUTSIDE_GRACE_MS);
  const heartbeatCutoff = new Date(now - HEARTBEAT_TIMEOUT_MS);

  const [outsideSnap, staleSnap] = await Promise.all([
    db.collectionGroup("users")
      .where("outsideRadiusSince", "<=", outsideCutoff)
      .get(),
    db.collectionGroup("users")
      .where("lastSeenAt", "<=", heartbeatCutoff)
      .get(),
  ]);

  // Merge + deduplicate
  const staleDocs = new Map<string, FirebaseFirestore.QueryDocumentSnapshot>();
  for (const doc of [...outsideSnap.docs, ...staleSnap.docs]) {
    staleDocs.set(doc.ref.path, doc);
  }

  const affectedVenueIds = new Set<string>();
  let evicted = 0;

  const evictions = Array.from(staleDocs.values()).map(async (presenceDoc) => {
    const data = presenceDoc.data();
    const uid = data["uid"] as string;
    const venueSessionId = data["venueSessionId"] as string;
    const venueId = presenceDoc.ref.parent.parent?.id;
    if (!venueId) return;

    try {
      const batch = db.batch();
      batch.delete(presenceDoc.ref);

      const userRef = db.collection("users").doc(uid);
      const userSnap = await userRef.get();
      if (userSnap.data()?.["currentVenueId"] === venueId) {
        batch.update(userRef, {
          currentVenueId: null,
          currentVenueSessionId: null,
        });
      }

      await batch.commit();
      affectedVenueIds.add(venueId);
      evicted++;

      // Cancel pending pings
      const pending = await db
        .collection("ping_requests")
        .where("fromUid", "==", uid)
        .where("venueSessionId", "==", venueSessionId)
        .where("status", "==", "pending")
        .get();
      if (!pending.empty) {
        const cancelBatch = db.batch();
        pending.docs.forEach((d) => cancelBatch.update(d.ref, { status: "cancelled" }));
        await cancelBatch.commit();
      }
    } catch (err) {
      console.error(`sweepPresenceNow: failed to evict uid=${uid}`, err);
    }
  });

  await Promise.allSettled(evictions);

  // Recalculate liveCount for every affected venue
  const venuesFixed = affectedVenueIds.size;
  const fixes = Array.from(affectedVenueIds).map(async (venueId) => {
    try {
      const remaining = await db
        .collection("venue_presence")
        .doc(venueId)
        .collection("users")
        .count()
        .get();
      const trueCount = remaining.data().count;
      await db.collection("venues").doc(venueId).update({ liveCount: trueCount });
    } catch (err) {
      console.error(`sweepPresenceNow: liveCount fix failed for venue=${venueId}`, err);
    }
  });

  await Promise.allSettled(fixes);

  console.log(`sweepPresenceNow: evicted=${evicted} venuesFixed=${venuesFixed}`);
  return { evicted, venuesFixed };
});
