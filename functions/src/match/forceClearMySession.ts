// ─────────────────────────────────────────────────────────────────────────────
//  forceClearMySession — DEBUG-ONLY callable
//  Clears activeChatSessionId from the caller's user doc so a stuck tester
//  can recover without needing to use the Emulator UI.
//  Only runs when FUNCTIONS_EMULATOR=true; throws in production.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

const IS_EMULATOR = process.env.FUNCTIONS_EMULATOR === "true";

export const forceClearMySession = onCall(async (request) => {
  if (!IS_EMULATOR) {
    throw new HttpsError("failed-precondition", "Only available in the emulator.");
  }

  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const db = getFirestore();
  await db.collection("users").doc(uid).update({
    activeChatSessionId: FieldValue.delete(),
  });

  return { ok: true };
});
