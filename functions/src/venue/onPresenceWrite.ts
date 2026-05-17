// ─────────────────────────────────────────────────────────────────────────────
//  onPresenceWrite — Firestore trigger
//  Spec: BACKEND_SPEC.md §5.3
//
//  Trigger: venue_presence/{venueId}/users/{uid} on create or delete.
//  Maintains venues/{venueId}.liveCount as an atomic counter.
// ─────────────────────────────────────────────────────────────────────────────

import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

export const onPresenceWrite = onDocumentWritten(
  "venue_presence/{venueId}/users/{uid}",
  async (event) => {
    const venueId = event.params["venueId"];
    const wasPresent = event.data?.before.exists ?? false;
    const isPresent = event.data?.after.exists ?? false;

    // Only adjust liveCount on actual create or delete (not updates)
    if (wasPresent === isPresent) return;

    const db = getFirestore();
    const venueRef = db.collection("venues").doc(venueId);

    if (isPresent && !wasPresent) {
      // User checked in
      await venueRef.update({ liveCount: FieldValue.increment(1) });
    } else {
      // User left — prevent going below zero
      const venueSnap = await venueRef.get();
      const currentCount = (venueSnap.data()?.["liveCount"] as number) ?? 0;
      if (currentCount > 0) {
        await venueRef.update({ liveCount: FieldValue.increment(-1) });
      }
    }
  }
);
