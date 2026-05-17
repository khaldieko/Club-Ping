// ─────────────────────────────────────────────────────────────────────────────
//  extendChatSession — callable CF
//  Spec: BACKEND_SPEC.md §5.6 / BUILD_GUIDE.md §12.6
//
//  Input:  { sessionId: string }
//  Output: { endsAt: string (ISO) }
//
//  Costs 1 ping. Adds EXTENSION_MINUTES to endsAt.
//  Both participants can extend independently (each costs 1 ping).
//  Max EXTENSION_MINUTES: 10.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { debitPing } from "../pings/debitPing";

const EXTENSION_MS = 10 * 60 * 1000; // 10 minutes

export const extendChatSession = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const { sessionId } = request.data as { sessionId: string };
  if (!sessionId) {
    throw new HttpsError("invalid-argument", "sessionId required.");
  }

  const db = getFirestore();

  // Pre-read session outside transaction
  const sessionSnap = await db.collection("chat_sessions").doc(sessionId).get();
  if (!sessionSnap.exists) {
    throw new HttpsError("not-found", "Chat session not found.");
  }
  const session = sessionSnap.data()!;

  // Verify caller is a participant
  const userIds = session["userIds"] as string[];
  if (!userIds.includes(uid)) {
    throw new HttpsError("permission-denied", "Not a participant in this session.");
  }

  // Session must be active
  if (session["state"] !== "active") {
    throw new HttpsError("failed-precondition", "Session is not active.");
  }

  let newEndsAt: Date | null = null;

  await db.runTransaction(async (tx) => {
    // Re-read session inside tx for consistency
    const sessionRef = db.collection("chat_sessions").doc(sessionId);
    const sessionRefresh = await tx.get(sessionRef);

    if (!sessionRefresh.exists || sessionRefresh.data()?.["state"] !== "active") {
      throw new HttpsError("failed-precondition", "Session is no longer active.");
    }

    const currentEndsAt = (sessionRefresh.data()!["endsAt"] as FirebaseFirestore.Timestamp).toDate();
    newEndsAt = new Date(currentEndsAt.getTime() + EXTENSION_MS);

    // Debit 1 ping (throws if insufficient)
    await debitPing({
      db,
      tx,
      uid,
      reason: "extend_chat",
      refId: sessionId,
    });

    // Extend session
    tx.update(sessionRef, {
      endsAt: newEndsAt,
      extensionsCount: FieldValue.increment(1),
      extendedBy: FieldValue.arrayUnion(uid),
      warningSentAt: null, // reset so warning fires again near new expiry
    });
  });

  return { endsAt: newEndsAt!.toISOString() };
});
