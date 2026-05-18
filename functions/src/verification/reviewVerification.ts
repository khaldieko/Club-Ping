// ─────────────────────────────────────────────────────────────────────────────
//  reviewVerification — Callable (v2, admin-only)
//  Spec: BACKEND_SPEC.md §5.2 / BUILD_GUIDE.md §16
//
//  Input: { uid: string, decision: "approved"|"rejected", reason?: string }
//
//  Called by the moderation console (admin/index.html behind Firebase Auth
//  with custom "admin" claim). Not callable from the regular Flutter app.
//
//  On approve: sets users.verified = true, verificationStatus = "approved".
//  On reject:  sets users.verified = false, verificationStatus = "rejected",
//              chat-creation gate re-locks until user resubmits.
//  Sends a push notification to the user in both cases.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { sendPushToUser } from "../utils/sendPush";

interface ReviewInput {
  uid: string;
  decision: "approved" | "rejected";
  reason?: string;
}

export const reviewVerification = onCall(async (request) => {
  // Admin-only: require the "admin" custom claim
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Must be signed in.");
  }
  if (!request.auth.token?.["admin"]) {
    throw new HttpsError(
      "permission-denied",
      "Only admins can review verifications."
    );
  }

  const { uid, decision, reason } = request.data as ReviewInput;
  if (!uid || !decision) {
    throw new HttpsError("invalid-argument", "uid and decision are required.");
  }
  if (decision !== "approved" && decision !== "rejected") {
    throw new HttpsError(
      "invalid-argument",
      "decision must be approved or rejected."
    );
  }

  const db = getFirestore();
  const now = FieldValue.serverTimestamp();
  const reviewerUid = request.auth.uid;

  const batch = db.batch();

  // Update verification doc
  batch.update(db.collection("verifications").doc(uid), {
    status: decision,
    reviewedAt: now,
    reviewerUid,
    rejectionReason: reason ?? null,
  });

  // Update user doc
  if (decision === "approved") {
    batch.update(db.collection("users").doc(uid), {
      verified: true,
      verificationStatus: "approved",
    });
  } else {
    batch.update(db.collection("users").doc(uid), {
      verified: false,
      verificationStatus: "rejected",
    });
  }

  await batch.commit();

  // Send push notification to the user
  const pushTitle =
    decision === "approved" ? "You're verified ✓" : "Verification needs a redo";
  const pushBody =
    decision === "approved"
      ? "Tap to start chatting."
      : reason ?? "Please re-upload your ID and selfie.";
  const deepLink =
    decision === "approved" ? "clubping://profile" : "clubping://verify";

  await sendPushToUser(uid, pushTitle, pushBody, deepLink);

  console.log(
    `[reviewVerification] uid=${uid} decision=${decision} by ${reviewerUid}`
  );
  return { success: true };
});
