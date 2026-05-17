// ─────────────────────────────────────────────────────────────────────────────
//  pingRequestExpirer — scheduled CF (every 5 minutes)
//  Spec: BACKEND_SPEC.md §5.5 / BUILD_GUIDE.md §12.5
//
//  Marks ping_requests with status == "pending" and expiresAt < now
//  as status = "expired".
// ─────────────────────────────────────────────────────────────────────────────

import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

export const pingRequestExpirer = onSchedule("every 5 minutes", async () => {
  const db = getFirestore();
  const now = new Date();

  const expiredSnap = await db
    .collection("ping_requests")
    .where("status", "==", "pending")
    .where("expiresAt", "<", now)
    .limit(200)
    .get();

  if (expiredSnap.empty) return;

  // Commit in batches of 500
  const BATCH_SIZE = 500;
  const docs = expiredSnap.docs;

  for (let i = 0; i < docs.length; i += BATCH_SIZE) {
    const batch = db.batch();
    for (const doc of docs.slice(i, i + BATCH_SIZE)) {
      batch.update(doc.ref, {
        status: "expired",
        respondedAt: FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  console.log(`[pingRequestExpirer] Expired ${docs.length} ping request(s).`);
});
