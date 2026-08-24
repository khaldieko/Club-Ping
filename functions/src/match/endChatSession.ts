// ─────────────────────────────────────────────────────────────────────────────
//  endChatSession — callable CF
//  Spec: BACKEND_SPEC.md §5.6 / BUILD_GUIDE.md §12.6
//
//  Input:  { sessionId: string, reason?: "manual" | "block" }
//  Output: { ok: boolean }
//
//  Sets state = ended_manual (or ended_block).
//  The onChatSessionEnd Firestore trigger handles cleanup.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

export const endChatSession = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const { sessionId, reason = "manual" } = request.data as {
    sessionId: string;
    reason?: string;
  };

  if (!sessionId) {
    throw new HttpsError("invalid-argument", "sessionId required.");
  }

  const allowedReasons = ["manual", "block"];
  const endReason = allowedReasons.includes(reason) ? reason : "manual";
  const endState = endReason === "block" ? "ended_block" : "ended_manual";

  const db = getFirestore();

  const sessionRef = db.collection("chat_sessions").doc(sessionId);
  const sessionSnap = await sessionRef.get();

  if (!sessionSnap.exists) {
    throw new HttpsError("not-found", "Chat session not found.");
  }

  const session = sessionSnap.data()!;
  const userIds = session["userIds"] as string[];

  if (!userIds.includes(uid)) {
    throw new HttpsError("permission-denied", "Not a participant in this session.");
  }

  if (session["state"] !== "active") {
    // Already ended — idempotent success
    return { ok: true };
  }

  // Use a batch so session state + activeChatSessionId cleanup on both users
  // are written atomically. Do NOT rely solely on onChatSessionEnd trigger —
  // Firestore triggers are unreliable in the local emulator and fire with delay.
  const batch = db.batch();

  batch.update(sessionRef, {
    state: endState,
    endedAt: FieldValue.serverTimestamp(),
  });

  for (const participantUid of userIds) {
    batch.update(db.collection("users").doc(participantUid), {
      activeChatSessionId: FieldValue.delete(),
    });
  }

  await batch.commit();

  return { ok: true };
});
