// ─────────────────────────────────────────────────────────────────────────────
//  onChatMessage — Firestore trigger
//  Spec: BUILD_GUIDE.md §12.7 / BACKEND_SPEC.md §7.2
//
//  Fires when a new message is created in chat_sessions/{sessionId}/messages/{msgId}.
//  Sends a push notification with message preview to the OTHER participant.
//
//  Guards:
//    • Only fires on document CREATE (new messages, not edits)
//    • Session must be in 'active' state (not ended)
//    • Does NOT send push to the sender themselves
// ─────────────────────────────────────────────────────────────────────────────

import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { getFirestore }      from "firebase-admin/firestore";
import { sendPushToUser }    from "../utils/sendPush";

const MAX_PREVIEW_LEN = 100;

export const onChatMessage = onDocumentCreated(
  "chat_sessions/{sessionId}/messages/{msgId}",
  async (event) => {
    const msgData = event.data?.data();
    if (!msgData) return;

    const sessionId = event.params.sessionId;
    const senderId  = msgData["senderId"] as string | undefined;
    const text      = msgData["text"]     as string | undefined;

    if (!senderId) return;

    const db = getFirestore();

    // Load the session to get participants and state
    const sessionSnap = await db
      .collection("chat_sessions")
      .doc(sessionId)
      .get();

    if (!sessionSnap.exists) return;

    const session = sessionSnap.data()!;
    if (session["state"] !== "active") return;

    const userIds = session["userIds"] as string[] | undefined;
    if (!userIds || userIds.length !== 2) return;

    const recipientUid = userIds.find((id) => id !== senderId);
    if (!recipientUid) return;

    // Load sender display name for notification title
    const senderSnap = await db.collection("users").doc(senderId).get();
    const senderName: string =
      (senderSnap.data()?.["displayName"] as string | undefined) ?? "Someone";

    // Truncate preview
    const preview = text
      ? text.length > MAX_PREVIEW_LEN
        ? text.substring(0, MAX_PREVIEW_LEN) + "…"
        : text
      : "Sent a message";

    await sendPushToUser(
      recipientUid,
      senderName,
      preview,
      `clubping://chat/${sessionId}`
    );
  }
);
