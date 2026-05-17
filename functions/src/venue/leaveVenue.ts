// ─────────────────────────────────────────────────────────────────────────────
//  leaveVenue — callable CF
//  Spec: BACKEND_SPEC.md §5.3
//
//  Input:  none
//  Output: { status: string }
//
//  Manual leave. Deletes presence doc, cancels outgoing pending ping_requests
//  for the venue session, clears currentVenueId.
//  Active chat sessions are left running (they're governed by the timer).
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";

export const leaveVenue = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const db = getFirestore();

  const userSnap = await db.collection("users").doc(uid).get();
  const userData = userSnap.data() ?? {};
  const venueId = userData["currentVenueId"] as string | null ?? null;
  const venueSessionId = userData["currentVenueSessionId"] as string | null ?? null;

  if (!venueId) return { status: "not-checked-in" };

  const batch = db.batch();

  // Delete presence doc (liveCount decrement handled by onPresenceWrite trigger)
  batch.delete(
    db.collection("venue_presence").doc(venueId).collection("users").doc(uid)
  );

  // Clear user's venue fields
  batch.update(db.collection("users").doc(uid), {
    currentVenueId: null,
    currentVenueSessionId: null,
  });

  await batch.commit();

  // Cancel outgoing pending ping_requests for this venue session
  if (venueSessionId) {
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
  }

  return { status: "ok" };
});
