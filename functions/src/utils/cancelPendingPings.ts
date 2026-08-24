// ─────────────────────────────────────────────────────────────────────────────
//  cancelPendingPingsForSession
//  Shared helper: cancels all outbound pending ping_requests that originated
//  from a given venue session.  Called from leaveVenue, venuePresenceSweeper,
//  and any venue-switch path.
//
//  Query field: fromVenueSessionId — the session the SENDER was in when they
//  swiped right.  (venueSessionId on the doc is the TARGET's session and must
//  NOT be used here.)
// ─────────────────────────────────────────────────────────────────────────────

import { getFirestore } from "firebase-admin/firestore";

export async function cancelPendingPingsForSession(
  uid: string,
  fromVenueSessionId: string
): Promise<void> {
  const db = getFirestore();

  const pendingSnap = await db
    .collection("ping_requests")
    .where("fromUid", "==", uid)
    .where("fromVenueSessionId", "==", fromVenueSessionId)
    .where("status", "==", "pending")
    .get();

  if (pendingSnap.empty) return;

  const batch = db.batch();
  pendingSnap.docs.forEach((doc) => {
    batch.update(doc.ref, { status: "cancelled" });
  });
  await batch.commit();
}
