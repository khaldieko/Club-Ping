// ─────────────────────────────────────────────────────────────────────────────
//  venuePresenceSweeper — scheduled CF (every 1 minute)
//  Spec: BACKEND_SPEC.md §5.3
//
//  Two eviction criteria (a doc is evicted if EITHER is true):
//    1. outsideRadiusSince > 10 minutes (user wandered out of the venue).
//    2. lastSeenAt > 15 minutes (heartbeat gone silent — covers crash /
//       force-quit / emulator sessions killed without calling leaveVenue).
//
//  After evictions, each affected venue's liveCount is corrected by
//  counting the remaining presence docs (prevents counter drift).
// ─────────────────────────────────────────────────────────────────────────────

import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore } from "firebase-admin/firestore";
import { sendPushToUser } from "../utils/sendPush";

const OUTSIDE_GRACE_MS    = 10 * 60 * 1000; // 10 minutes outside radius
const HEARTBEAT_TIMEOUT_MS = 15 * 60 * 1000; // 15 minutes with no heartbeat

export const venuePresenceSweeper = onSchedule("every 1 minutes", async () => {
  const db = getFirestore();
  const now = Date.now();

  const outsideCutoff   = new Date(now - OUTSIDE_GRACE_MS);
  const heartbeatCutoff = new Date(now - HEARTBEAT_TIMEOUT_MS);

  // Pass 1: docs that have been outside the venue radius too long
  const [outsideSnap, heartbeatStaleSnap] = await Promise.all([
    db.collectionGroup("users")
      .where("outsideRadiusSince", "<=", outsideCutoff)
      .get(),
    // Pass 2: docs whose lastSeenAt has gone stale (crash / force-quit / emulator)
    db.collectionGroup("users")
      .where("lastSeenAt", "<=", heartbeatCutoff)
      .get(),
  ]);

  // Merge and deduplicate by document path
  const staleDocs = new Map<string, FirebaseFirestore.QueryDocumentSnapshot>();
  for (const doc of [...outsideSnap.docs, ...heartbeatStaleSnap.docs]) {
    staleDocs.set(doc.ref.path, doc);
  }

  if (staleDocs.size === 0) return;

  // Track which venues are affected so we can correct liveCount afterwards
  const affectedVenueIds = new Set<string>();

  const evictions = Array.from(staleDocs.values()).map(async (presenceDoc) => {
    const data = presenceDoc.data();
    const uid = data["uid"] as string;
    const venueSessionId = data["venueSessionId"] as string;

    // Extract venueId from path: venue_presence/{venueId}/users/{uid}
    const venueId = presenceDoc.ref.parent.parent?.id;
    if (!venueId) return;

    try {
      const batch = db.batch();

      // Delete presence doc (liveCount corrected in bulk below)
      batch.delete(presenceDoc.ref);

      // Clear user's venue fields only if they're still on this session
      const userRef = db.collection("users").doc(uid);
      const userSnap = await userRef.get();
      const userData = userSnap.data() ?? {};
      if (userData["currentVenueId"] === venueId) {
        batch.update(userRef, {
          currentVenueId: null,
          currentVenueSessionId: null,
        });
      }

      await batch.commit();
      affectedVenueIds.add(venueId);

      // Cancel outgoing pending ping_requests for this venue session
      const pendingPings = await db
        .collection("ping_requests")
        .where("fromUid", "==", uid)
        .where("venueSessionId", "==", venueSessionId)
        .where("status", "==", "pending")
        .get();

      if (!pendingPings.empty) {
        const cancelBatch = db.batch();
        pendingPings.docs.forEach((doc) => {
          cancelBatch.update(doc.ref, { status: "cancelled" });
        });
        await cancelBatch.commit();
      }

      // Push notification (fire-and-forget; don't let push failures abort eviction)
      sendPushToUser(
        uid,
        "You've left the venue",
        "Come back to keep matching.",
        `clubping://venue/${venueId}`
      ).catch(() => {/* ignore */});
    } catch (err) {
      console.error(`venuePresenceSweeper: failed to evict uid=${uid}`, err);
    }
  });

  await Promise.allSettled(evictions);

  // Correct liveCount for every affected venue by counting remaining docs.
  // This prevents counter drift from any missed increments/decrements.
  const liveCountFixes = Array.from(affectedVenueIds).map(async (venueId) => {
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
      console.error(`venuePresenceSweeper: failed to correct liveCount for venue=${venueId}`, err);
    }
  });

  await Promise.allSettled(liveCountFixes);
});
