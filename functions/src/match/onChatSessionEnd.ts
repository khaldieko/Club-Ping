// ─────────────────────────────────────────────────────────────────────────────
//  onChatSessionEnd — Firestore trigger
//  Spec: BACKEND_SPEC.md §5.6 / BUILD_GUIDE.md §12.6
//
//  Fires when chat_sessions/{sessionId} transitions to any ended_* state.
//  Actions:
//    1. Clears activeChatSessionId on both participants
//    2. Marks the associated match's ping_requests as resolved
//    3. Writes a chat_archives/{sessionId} summary doc
// ─────────────────────────────────────────────────────────────────────────────

import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

export const onChatSessionEnd = onDocumentUpdated(
  "chat_sessions/{sessionId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after) return;

    const wasActive = before["state"] === "active";
    const isEnded = (after["state"] as string).startsWith("ended_");

    // Only act on active → ended_* transitions
    if (!wasActive || !isEnded) return;

    const db = getFirestore();
    const sessionId = event.params.sessionId;
    const userIds = after["userIds"] as string[];
    const matchId = after["matchId"] as string | undefined;

    // 1. Clear activeChatSessionId on both participants via Promise.allSettled
    //    so a failure on one user doc can't block the rest of the cleanup.
    await Promise.allSettled(
      userIds.map((uid) =>
        db.collection("users").doc(uid).update({
          activeChatSessionId: FieldValue.delete(),
        })
      )
    );

    const batch = db.batch();

    // 2. Mark the associated ping_requests as resolved (scoped to this match)
    if (matchId) {
      const pingReqSnap = await db
        .collection("ping_requests")
        .where("status", "==", "matched")
        .get();

      // Filter client-side: only requests belonging to this match's user pair
      const sortedIds = [...userIds].sort();
      for (const doc of pingReqSnap.docs) {
        const d = doc.data();
        if (
          sortedIds.includes(d["fromUid"] as string) &&
          sortedIds.includes(d["toUid"] as string)
        ) {
          batch.update(doc.ref, { status: "resolved" });
        }
      }
    }

    // 3. Read all messages before archiving
    const messagesSnap = await db
      .collection("chat_sessions")
      .doc(sessionId)
      .collection("messages")
      .get();

    // 4. Write archive session summary
    batch.set(db.collection("chat_archives").doc(sessionId), {
      sessionId,
      matchId: matchId ?? null,
      userIds,
      venueId: after["venueId"] ?? null,
      state: after["state"],
      startedAt: after["startedAt"] ?? null,
      endedAt: after["endedAt"] ?? null,
      extensionsCount: after["extensionsCount"] ?? 0,
      messageCount: messagesSnap.size,
      archivedAt: FieldValue.serverTimestamp(),
    });

    await batch.commit();

    // 5. Archive + delete individual messages in batches of 499
    //    (2 ops per message: set archive + delete original)
    const BATCH_SIZE = 249;
    const msgDocs = messagesSnap.docs;
    for (let i = 0; i < msgDocs.length; i += BATCH_SIZE) {
      const msgBatch = db.batch();
      for (const msgDoc of msgDocs.slice(i, i + BATCH_SIZE)) {
        // Archive to chat_archives/{sessionId}/messages/{msgId}
        msgBatch.set(
          db.collection("chat_archives").doc(sessionId)
            .collection("messages").doc(msgDoc.id),
          { ...msgDoc.data(), archivedAt: FieldValue.serverTimestamp() }
        );
        // Delete from chat_sessions subcollection (removes from user view)
        msgBatch.delete(
          db.collection("chat_sessions").doc(sessionId)
            .collection("messages").doc(msgDoc.id)
        );
      }
      await msgBatch.commit();
    }

    console.log(
      `[onChatSessionEnd] Session ${sessionId} ended (${after["state"]}). ` +
      `Cleared ${userIds.length} activeChatSessionId(s). ` +
      `Archived + deleted ${msgDocs.length} message(s).`
    );
  }
);
