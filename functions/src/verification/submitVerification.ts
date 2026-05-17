// ─────────────────────────────────────────────────────────────────────────────
//  submitVerification — Callable
//  Spec: BACKEND_SPEC.md §5.2 / BUILD_GUIDE.md §16
//
//  Input: { idDocStoragePath: string, selfieStoragePath: string }
//
//  Creates verifications/{uid} with status: "pending".
//  Sets users/{uid}.verificationSubmitted = true.
//  RETURNS IMMEDIATELY — user does not wait for mod review.
//
//  Chat gate: verificationSubmitted = true AND verificationStatus != "rejected"
//  unlocks chat immediately upon this call.
// ─────────────────────────────────────────────────────────────────────────────

import { https } from "firebase-functions/v1";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

interface SubmitVerificationInput {
  idDocStoragePath: string;
  selfieStoragePath: string;
}

export const submitVerification = https.onCall(
  async (data: SubmitVerificationInput, context) => {
    if (!context.auth) {
      throw new https.HttpsError("unauthenticated", "Must be signed in.");
    }

    const uid = context.auth.uid;
    const { idDocStoragePath, selfieStoragePath } = data;

    if (!idDocStoragePath || !selfieStoragePath) {
      throw new https.HttpsError(
        "invalid-argument",
        "Both idDocStoragePath and selfieStoragePath are required."
      );
    }

    const db = getFirestore();
    const now = FieldValue.serverTimestamp();

    // Check if already approved — don't allow re-submission
    const existingSnap = await db.collection("verifications").doc(uid).get();
    if (existingSnap.exists && existingSnap.data()?.["status"] === "approved") {
      return { success: true, alreadyApproved: true };
    }

    const batch = db.batch();

    // Create / overwrite verification doc
    batch.set(db.collection("verifications").doc(uid), {
      status: "pending",
      idDocPath: idDocStoragePath,
      selfiePath: selfieStoragePath,
      submittedAt: now,
      reviewedAt: null,
      reviewerUid: null,
      rejectionReason: null,
    });

    // Update user doc — only safe fields
    batch.update(db.collection("users").doc(uid), {
      verificationSubmitted: true,
      verificationStatus: "pending",
    });

    await batch.commit();

    console.log(`[submitVerification] uid=${uid} submitted verification`);
    return { success: true, alreadyApproved: false };
  }
);
