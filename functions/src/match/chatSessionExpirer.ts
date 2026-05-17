// ─────────────────────────────────────────────────────────────────────────────
//  chatSessionExpirer — scheduled CF (every 1 minute)
//  Spec: BACKEND_SPEC.md §5.6 / BUILD_GUIDE.md §12.6
//
//  For each chat_sessions where state == "active" and endsAt < now,
//  sets state = "ended_timeout" and endedAt = serverTimestamp().
//  The onChatSessionEnd Firestore trigger handles cleanup.
// ─────────────────────────────────────────────────────────────────────────────

import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

export const chatSessionExpirer = onSchedule("every 1 minutes", async () => {
  const db = getFirestore();
  const now = new Date();

  const expiredSnap = await db
    .collection("chat_sessions")
    .where("state", "==", "active")
    .where("endsAt", "<", now)
    .limit(100)
    .get();

  if (expiredSnap.empty) return;

  const batch = db.batch();

  for (const doc of expiredSnap.docs) {
    batch.update(doc.ref, {
      state: "ended_timeout",
      endedAt: FieldValue.serverTimestamp(),
    });
  }

  await batch.commit();

  console.log(`[chatSessionExpirer] Expired ${expiredSnap.size} session(s).`);
});
