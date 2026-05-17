// ─────────────────────────────────────────────────────────────────────────────
//  unblockUser — callable CF
//  Spec: BUILD_GUIDE.md §16.2 / BACKEND_SPEC.md §5.6
//
//  Input:  { targetUid: string }
//  Output: { ok: true }
//
//  Deletes the caller's canonical block doc.
//  Idempotent — if no block exists, returns ok immediately.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";

export const unblockUser = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Login required.");

  const { targetUid } = request.data as { targetUid?: string };

  if (!targetUid || typeof targetUid !== "string" || !targetUid.trim()) {
    throw new HttpsError("invalid-argument", "targetUid is required.");
  }

  const db         = getFirestore();
  const blockDocId = `${uid}_${targetUid}`;
  const blockSnap  = await db.collection("blocks").doc(blockDocId).get();

  // Idempotent — already unblocked
  if (!blockSnap.exists) return { ok: true };

  // Safety: only the blocker may unblock
  if (blockSnap.data()?.["blockerUid"] !== uid) {
    throw new HttpsError(
      "permission-denied",
      "Only the user who created the block can remove it."
    );
  }

  await db.collection("blocks").doc(blockDocId).delete();

  console.log(`[unblockUser] uid=${uid} unblocked targetUid=${targetUid}`);
  return { ok: true };
});
