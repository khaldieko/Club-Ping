// ─────────────────────────────────────────────────────────────────────────────
//  registerFcmToken — Callable Cloud Function
//  Spec: BUILD_GUIDE.md §12.7 / BACKEND_SPEC.md §7.1
//
//  Upserts or removes an FCM device token on the caller's user doc.
//  Called by notification_service.dart on token refresh and on logout.
//
//  Input:  { token: string, action: 'add' | 'remove' }
//  Output: { ok: true }
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue }  from "firebase-admin/firestore";

export const registerFcmToken = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Login required.");

  const { token, action } = request.data as { token?: string; action?: string };

  if (!token || typeof token !== "string" || token.trim() === "") {
    throw new HttpsError("invalid-argument", "token is required.");
  }
  if (action !== "add" && action !== "remove") {
    throw new HttpsError("invalid-argument", "action must be 'add' or 'remove'.");
  }

  const db = getFirestore();
  const userRef = db.collection("users").doc(uid);

  if (action === "add") {
    await userRef.update({
      fcmTokens: FieldValue.arrayUnion(token.trim()),
    });
  } else {
    await userRef.update({
      fcmTokens: FieldValue.arrayRemove(token.trim()),
    });
  }

  return { ok: true };
});
