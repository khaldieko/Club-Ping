// ─────────────────────────────────────────────────────────────────────────────
//  venuePresenceSweeper — scheduled CF (every 1 minute)
//  Spec: BACKEND_SPEC.md §5.3
//
//  Evicts users whose outsideRadiusSince > 10 minutes.
//  Performs the same steps as leaveVenue and sends a push notification.
// ─────────────────────────────────────────────────────────────────────────────

import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore } from "firebase-admin/firestore";
import { sendPushToUser } from "../utils/sendPush";

const GRACE_PERIOD_MS = 10 * 60 * 1000; // 10 minutes

export const venuePresenceSweeper = onSchedule("every 1 minutes", async () => {
  const db = getFirestore();
  const cutoff = new Date(Date.now() - GRACE_PERIOD_MS);

  // collectionGroup query across all venue_presence/{venueId}/users subcollections
  const staleSnap = await db
    .collectionGroup("users")
    .where("outsideRadiusSince", "<=", cutoff)
    .get();

  if (staleSnap.empty) return;

  const evictions = staleSnap.docs.map(async (presenceDoc) => {
    const data = presenceDoc.data();
    const uid = data["uid"] as string;
    const venueSessionId = data["venueSessionId"] as string;

    // Extract venueId from path: venue_presence/{venueId}/users/{uid}
    const venueId = presenceDoc.ref.parent.parent?.id;
    if (!venueId) return;

    try {
      const batch = db.batch();

      // Delete presence doc
      batch.delete(presenceDoc.ref);

      // Clear user's venue fields only if they're still checked into THIS venue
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

      // Push notification
      await sendPushToUser(
        uid,
        "You've left the venue",
        "Come back to keep matching.",
        `clubping://venue/${venueId}`
      );
    } catch (err) {
      console.error(`venuePresenceSweeper: failed to evict uid=${uid}`, err);
    }
  });

  await Promise.allSettled(evictions);
});
