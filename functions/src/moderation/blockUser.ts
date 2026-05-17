// ─────────────────────────────────────────────────────────────────────────────
//  blockUser — callable CF
//  Spec: BUILD_GUIDE.md §16.2 / BACKEND_SPEC.md §5.6
//
//  Input:  { targetUid: string }
//  Output: { ok: true }
//
//  Actions:
//    1. Idempotency check — already blocked → return ok immediately
//    2. Create blocks/{uid}_{targetUid}  (canonical doc, blockerUid = caller)
//    3. Force-end any active chat_session between the two parties
//       (state = 'ended_block'; onChatSessionEnd trigger handles cleanup)
//
//  Note: swipeRight already checks both blocks/A_B and blocks/B_A by doc ID,
//  so a single canonical doc is sufficient to block swiping in both directions.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

export const blockUser = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Login required.");

  const { targetUid } = request.data as { targetUid?: string };

  if (!targetUid || typeof targetUid !== "string" || !targetUid.trim()) {
    throw new HttpsError("invalid-argument", "targetUid is required.");
  }
  if (uid === targetUid) {
    throw new HttpsError("invalid-argument", "Cannot block yourself.");
  }

  const db         = getFirestore();
  const blockDocId = `${uid}_${targetUid}`;

  // ── Idempotency ─────────────────────────────────────────────────────────────
  const existing = await db.collection("blocks").doc(blockDocId).get();
  if (existing.exists) return { ok: true };

  // ── Write block doc ─────────────────────────────────────────────────────────
  await db.collection("blocks").doc(blockDocId).set({
    blockerUid: uid,
    blockedUid: targetUid,
    createdAt:  FieldValue.serverTimestamp(),
  });

  // ── Force-end any shared active session ─────────────────────────────────────
  // Query sessions where caller is a participant and state is active.
  // Then filter client-side for the target (Firestore can't filter on two
  // separate array-contains conditions in a single query).
  const activeSessions = await db
    .collection("chat_sessions")
    .where("userIds", "array-contains", uid)
    .where("state", "==", "active")
    .get();

  for (const doc of activeSessions.docs) {
    const ids = doc.data()["userIds"] as string[];
    if (ids.includes(targetUid)) {
      await doc.ref.update({
        state:   "ended_block",
        endedAt: FieldValue.serverTimestamp(),
      });
      // onChatSessionEnd Firestore trigger handles clearing activeChatSessionId,
      // archiving messages, and resolving ping_requests automatically.
    }
  }

  console.log(`[blockUser] uid=${uid} blocked targetUid=${targetUid}`);
  return { ok: true };
});
