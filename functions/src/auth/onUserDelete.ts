// ─────────────────────────────────────────────────────────────────────────────
//  onUserDelete — Auth trigger
//  Spec: BACKEND_SPEC.md §5.1 / BUILD_GUIDE.md §12
//
//  Fires when a Firebase Auth user is deleted (account deletion flow).
//  Cascades:
//    - Removes venue_presence for all venues
//    - Cancels all pending ping_requests
//    - Force-ends any active chat session (ended_manual)
//    - Deletes users/{uid} and verifications/{uid}
// ─────────────────────────────────────────────────────────────────────────────

import { auth } from "firebase-functions/v1";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

export const onUserDelete = auth.user().onDelete(async (user) => {
  const db = getFirestore();
  const uid = user.uid;
  const now = FieldValue.serverTimestamp();

  try {
    // 1. Get the user doc to find currentVenueId and activeChatSessionId
    const userSnap = await db.collection("users").doc(uid).get();
    const userData = userSnap.data() ?? {};
    const currentVenueId = userData["currentVenueId"] as string | null;
    const activeChatSessionId = userData["activeChatSessionId"] as string | null;

    const batch = db.batch();

    // 2. Remove venue presence
    if (currentVenueId) {
      const presenceRef = db
        .collection("venue_presence")
        .doc(currentVenueId)
        .collection("users")
        .doc(uid);
      batch.delete(presenceRef);

      // Decrement liveCount
      batch.update(db.collection("venues").doc(currentVenueId), {
        liveCount: FieldValue.increment(-1),
      });
    }

    // 3. Force-end active chat session
    if (activeChatSessionId) {
      const sessionRef = db.collection("chat_sessions").doc(activeChatSessionId);
      batch.update(sessionRef, {
        state: "ended_manual",
        endedAt: now,
      });

      // Clear activeChatSessionId on the other participant
      const sessionSnap = await sessionRef.get();
      if (sessionSnap.exists) {
        const userIds = sessionSnap.data()?.["userIds"] as string[] ?? [];
        const otherUid = userIds.find((id) => id !== uid);
        if (otherUid) {
          batch.update(db.collection("users").doc(otherUid), {
            activeChatSessionId: null,
          });
        }
      }
    }

    // 4. Delete user doc and verification doc
    batch.delete(db.collection("users").doc(uid));
    batch.delete(db.collection("verifications").doc(uid));

    await batch.commit();

    // 5. Cancel pending ping_requests (separate query — can't do in batch above)
    const outgoingSnap = await db
      .collection("ping_requests")
      .where("fromUid", "==", uid)
      .where("status", "==", "pending")
      .get();

    const cancelBatch = db.batch();
    for (const doc of outgoingSnap.docs) {
      cancelBatch.update(doc.ref, { status: "cancelled" });
    }
    await cancelBatch.commit();

    console.log(`[onUserDelete] Cleaned up user ${uid}`);
  } catch (err) {
    console.error(`[onUserDelete] Error cleaning up user ${uid}:`, err);
  }
});
