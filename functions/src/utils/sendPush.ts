// ─────────────────────────────────────────────────────────────────────────────
//  sendPush — shared FCM utility
//  Used by all Cloud Functions that need to send push notifications.
//  Spec: BACKEND_SPEC.md §8
// ─────────────────────────────────────────────────────────────────────────────

import { getMessaging } from "firebase-admin/messaging";
import { getFirestore } from "firebase-admin/firestore";

/**
 * Sends a push notification to all FCM tokens registered for a given user.
 * Stale tokens (registration-not-registered) are pruned automatically.
 */
export async function sendPushToUser(
  uid: string,
  title: string,
  body: string,
  deepLink?: string
): Promise<void> {
  const db = getFirestore();
  const messaging = getMessaging();

  const userSnap = await db.collection("users").doc(uid).get();
  if (!userSnap.exists) return;

  const tokens: string[] = userSnap.data()?.["fcmTokens"] ?? [];
  if (tokens.length === 0) return;

  const data: Record<string, string> = {};
  if (deepLink) data["deepLink"] = deepLink;

  const message = {
    notification: { title, body },
    data,
    apns: {
      payload: {
        aps: {
          alert: { title, body },
          sound: "default",
          badge: 1,
        },
      },
    },
    android: {
      notification: { title, body, sound: "default" },
    },
  };

  const staleTokens: string[] = [];

  for (const token of tokens) {
    try {
      await messaging.send({ ...message, token });
    } catch (err: unknown) {
      const code = (err as { code?: string }).code;
      if (
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token"
      ) {
        staleTokens.push(token);
      }
    }
  }

  // Prune stale tokens
  if (staleTokens.length > 0) {
    const remaining = tokens.filter((t) => !staleTokens.includes(t));
    await db.collection("users").doc(uid).update({ fcmTokens: remaining });
  }
}

/**
 * Sends to multiple users in parallel. Errors are logged but not thrown.
 */
export async function sendPushToUsers(
  uids: string[],
  title: string,
  body: string,
  deepLink?: string
): Promise<void> {
  await Promise.allSettled(
    uids.map((uid) => sendPushToUser(uid, title, body, deepLink))
  );
}
