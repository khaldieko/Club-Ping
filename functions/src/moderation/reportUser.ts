// ─────────────────────────────────────────────────────────────────────────────
//  reportUser — callable CF
//  Spec: BUILD_GUIDE.md §16.3 / BACKEND_SPEC.md §5.6
//
//  Input:  { targetUid: string, reason: string, context?: string }
//  Output: { ok: true, reportId: string }
//
//  Actions:
//    1. Validate input + reason whitelist
//    2. Create reports/{reportId} doc (status: pending)
//    3. End any active chat session between reporter and reported
//       (state = 'ended_report') — does NOT auto-block per spec
//
//  Reason values (must match client enum):
//    harassment | inappropriate_content | spam | fake_profile | underage | other
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { v4 as uuidv4 } from "uuid";

const VALID_REASONS = new Set([
  "harassment",
  "inappropriate_content",
  "spam",
  "fake_profile",
  "underage",
  "other",
]);

export const reportUser = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Login required.");

  const { targetUid, reason, context } = request.data as {
    targetUid?: string;
    reason?:    string;
    context?:   string;
  };

  // ── Input validation ────────────────────────────────────────────────────────
  if (!targetUid || typeof targetUid !== "string" || !targetUid.trim()) {
    throw new HttpsError("invalid-argument", "targetUid is required.");
  }
  if (uid === targetUid) {
    throw new HttpsError("invalid-argument", "Cannot report yourself.");
  }
  if (!reason || !VALID_REASONS.has(reason)) {
    throw new HttpsError(
      "invalid-argument",
      `reason must be one of: ${[...VALID_REASONS].join(", ")}`
    );
  }

  const db       = getFirestore();
  const reportId = uuidv4();

  // ── Create report document ──────────────────────────────────────────────────
  await db.collection("reports").doc(reportId).set({
    reportId,
    reporterUid: uid,
    reportedUid: targetUid,
    reason,
    context:     context?.trim() ?? null,
    status:      "pending",   // pending | reviewed | dismissed
    createdAt:   FieldValue.serverTimestamp(),
    reviewedAt:  null,
    reviewedBy:  null,
  });

  // ── End active shared session (does NOT auto-block) ─────────────────────────
  const activeSessions = await db
    .collection("chat_sessions")
    .where("userIds", "array-contains", uid)
    .where("state", "==", "active")
    .get();

  for (const doc of activeSessions.docs) {
    const ids = doc.data()["userIds"] as string[];
    if (ids.includes(targetUid)) {
      await doc.ref.update({
        state:   "ended_report",
        endedAt: FieldValue.serverTimestamp(),
      });
    }
  }

  console.log(
    `[reportUser] reportId=${reportId} reporter=${uid} reported=${targetUid} reason=${reason}`
  );
  return { ok: true, reportId };
});
