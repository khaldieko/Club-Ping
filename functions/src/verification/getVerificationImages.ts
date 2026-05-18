// ─────────────────────────────────────────────────────────────────────────────
//  getVerificationImages — Callable (v2, admin-only)
//  Spec: BACKEND_SPEC.md §5.2 / BUILD_GUIDE.md §16
//
//  Input:  { uid: string }
//  Output: { idUrl: string, selfieUrl: string }
//
//  Returns temporary signed Storage URLs for a user's verification images.
//  Storage rules deny client reads — only this function can serve them.
//  Signed URLs expire in 1 hour.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getStorage } from "firebase-admin/storage";

export const getVerificationImages = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Must be signed in.");
  }
  if (!request.auth.token?.["admin"]) {
    throw new HttpsError("permission-denied", "Admin only.");
  }

  const { uid } = request.data as { uid: string };
  if (!uid) {
    throw new HttpsError("invalid-argument", "uid is required.");
  }

  const bucket = getStorage().bucket();
  const expires = Date.now() + 60 * 60 * 1000; // 1 hour

  const [idUrl] = await bucket
    .file(`verifications/${uid}/id.jpg`)
    .getSignedUrl({ action: "read", expires });

  const [selfieUrl] = await bucket
    .file(`verifications/${uid}/selfie.jpg`)
    .getSignedUrl({ action: "read", expires });

  return { idUrl, selfieUrl };
});
