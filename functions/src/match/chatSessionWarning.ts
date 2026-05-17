// ─────────────────────────────────────────────────────────────────────────────
//  chatSessionWarning — scheduled CF (every 1 minute)
//  Spec: BACKEND_SPEC.md §5.6 / BUILD_GUIDE.md §12.6
//
//  For each active session where endsAt - now ∈ [110s, 130s]
//  and warningSentAt == null:
//    • sends "2 minutes left" push to both participants
//    • sets warningSentAt = serverTimestamp()
// ─────────────────────────────────────────────────────────────────────────────

import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { sendPushToUsers } from "../utils/sendPush";

const WARNING_LOWER_MS = 110 * 1000; // 1m 50s
const WARNING_UPPER_MS = 130 * 1000; // 2m 10s

export const chatSessionWarning = onSchedule("every 1 minutes", async () => {
  const db = getFirestore();
  const now = new Date();

  // Window: endsAt ∈ [now + 110s, now + 130s]
  const lowerBound = new Date(now.getTime() + WARNING_LOWER_MS);
  const upperBound = new Date(now.getTime() + WARNING_UPPER_MS);

  const warningSnap = await db
    .collection("chat_sessions")
    .where("state", "==", "active")
    .where("endsAt", ">=", lowerBound)
    .where("endsAt", "<=", upperBound)
    .where("warningSentAt", "==", null)
    .limit(100)
    .get();

  if (warningSnap.empty) return;

  const batch = db.batch();
  const pushPromises: Promise<void>[] = [];

  for (const doc of warningSnap.docs) {
    const session = doc.data();
    const userIds = session["userIds"] as string[];

    batch.update(doc.ref, {
      warningSentAt: FieldValue.serverTimestamp(),
    });

    pushPromises.push(
      sendPushToUsers(
        userIds,
        "⏱ 2 minutes left!",
        "Extend your session or say goodbye soon.",
        `clubping://chat/${doc.id}`
      )
    );
  }

  await batch.commit();
  await Promise.allSettled(pushPromises);

  console.log(`[chatSessionWarning] Warned ${warningSnap.size} session(s).`);
});
