// ─────────────────────────────────────────────────────────────────────────────
//  swipeRight — callable CF (the most important function in the app)
//  Spec: BACKEND_SPEC.md §5.5 / BUILD_GUIDE.md §12.5
//
//  Input:  { targetUid: string, venueId: string }
//  Output: { matched: boolean, sessionId?: string, matchId?: string,
//             requiresVerification?: boolean }
//
//  Pseudocode (per BUILD_GUIDE §12.5):
//    1. Auth + input validation
//    2. Block check (both directions)
//    3. Validate caller is in venue, not in active session
//    4. Validate target is in venue and showOnRadar
//    5. Prevent double-ping (existing caller→target pending request)
//    6. Atomic transaction:
//       a. debitPing (caller)
//       b. Check inbound ping_request (target→caller, status=pending)
//       c. Mutual → match + chat_session + update both users
//       d. Not mutual → create ping_request with target's venueSessionId
//    7. Push on mutual match
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { v4 as uuidv4 } from "uuid";
import { debitPing } from "../pings/debitPing";
import { sendPushToUsers } from "../utils/sendPush";

const SESSION_DURATION_MS = 20 * 60 * 1000; // 20 minutes
const PING_REQUEST_TTL_MS = 1 * 60 * 60 * 1000; // 1 hour

// True when running inside the Firebase Functions emulator.
// In the emulator test accounts have verificationSubmitted=false, so we skip
// the verification gate entirely and always create the full chat session.
const IS_EMULATOR = process.env.FUNCTIONS_EMULATOR === "true";

function canChat(userData: FirebaseFirestore.DocumentData): boolean {
  return (
    (userData["verificationSubmitted"] as boolean) === true &&
    userData["verificationStatus"] !== "rejected"
  );
}

export const swipeRight = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const { targetUid, venueId } = request.data as {
    targetUid: string;
    venueId: string;
  };

  if (!targetUid || !venueId) {
    throw new HttpsError("invalid-argument", "targetUid and venueId required.");
  }
  if (uid === targetUid) {
    throw new HttpsError("invalid-argument", "Cannot swipe on yourself.");
  }

  const db = getFirestore();
  const now = new Date();

  // ── Pre-transaction reads ─────────────────────────────────────────────────

  // 1. Read caller
  const callerSnap = await db.collection("users").doc(uid).get();
  if (!callerSnap.exists) throw new HttpsError("not-found", "User not found.");
  const caller = callerSnap.data()!;

  if (caller["currentVenueId"] !== venueId) {
    throw new HttpsError("failed-precondition", "You are not checked in to this venue.");
  }
  if (caller["activeChatSessionId"]) {
    throw new HttpsError("failed-precondition", "Finish your current chat session first.");
  }

  const callerVenueSessionId = caller["currentVenueSessionId"] as string;

  // 2. Read target
  const targetSnap = await db.collection("users").doc(targetUid).get();
  if (!targetSnap.exists) throw new HttpsError("not-found", "Target user not found.");
  const target = targetSnap.data()!;

  if (target["currentVenueId"] !== venueId) {
    throw new HttpsError("failed-precondition", "Target user is not in this venue.");
  }
  if (!(target["showOnRadar"] as boolean)) {
    throw new HttpsError("failed-precondition", "Target user is not on the radar.");
  }

  const targetVenueSessionId = target["currentVenueSessionId"] as string;

  // 3. Block check — both directions
  const [blockAB, blockBA] = await Promise.all([
    db.collection("blocks").doc(`${uid}_${targetUid}`).get(),
    db.collection("blocks").doc(`${targetUid}_${uid}`).get(),
  ]);
  if (blockAB.exists || blockBA.exists) {
    throw new HttpsError("permission-denied", "Cannot swipe on a blocked user.");
  }

  // 4. Check for existing outbound caller→target pending request (prevent double-ping)
  const existingOutbound = await db
    .collection("ping_requests")
    .where("fromUid", "==", uid)
    .where("toUid", "==", targetUid)
    .where("status", "==", "pending")
    .limit(1)
    .get();
  if (!existingOutbound.empty) {
    throw new HttpsError("already-exists", "You already have a pending ping to this person.");
  }

  // 5. Check for inbound ping_request (target→caller, pending) — mutual detection
  const inboundSnap = await db
    .collection("ping_requests")
    .where("fromUid", "==", targetUid)
    .where("toUid", "==", uid)
    .where("status", "==", "pending")
    .limit(1)
    .get();

  const inboundDoc = inboundSnap.empty ? null : inboundSnap.docs[0];

  // ── Firestore transaction ─────────────────────────────────────────────────
  const matchId = uuidv4();
  const sessionId = uuidv4();
  const requestId = uuidv4();
  let isMutual = false;
  let requiresVerification = false;

  await db.runTransaction(async (tx) => {
    // Re-read inbound ping_request inside tx for strong consistency.
    // Also validate it belongs to the CURRENT venue session so stale pings
    // from a previous visit don't trigger a false mutual match.
    let inboundStillPending = false;
    if (inboundDoc) {
      const inboundRefresh = await tx.get(inboundDoc.ref);
      const inboundData = inboundRefresh.data();
      inboundStillPending =
        inboundRefresh.exists &&
        inboundData?.["status"] === "pending" &&
        inboundData?.["venueId"] === venueId &&
        // venueSessionId on the inbound doc is the CALLER's (uid's) session id.
        // Verify it matches the caller's CURRENT session to reject stale pings.
        inboundData?.["venueSessionId"] === callerVenueSessionId &&
        // fromVenueSessionId on the inbound doc is the TARGET's session when
        // they sent the ping. Verify it matches the target's CURRENT session so
        // a ping from a previous visit by the target can't trigger a match.
        inboundData?.["fromVenueSessionId"] === targetVenueSessionId;
    }

    // Debit 1 ping (throws if insufficient balance)
    await debitPing({
      db,
      tx,
      uid,
      reason: "swipe",
      refId: inboundStillPending ? matchId : requestId,
    });

    if (inboundStillPending) {
      isMutual = true;

      // Verification gate: both must be canChat to start a session.
      // In the emulator, test accounts have verificationSubmitted=false, so we
      // skip the gate entirely and always create the full chat session.
      if (!IS_EMULATOR && (!canChat(caller) || !canChat(target))) {
        requiresVerification = true;

        // Mark inbound ping_request as matched (even without session)
        tx.update(inboundDoc!.ref, {
          status: "matched",
          respondedAt: FieldValue.serverTimestamp(),
        });

        // Create outbound ping_request also marked matched
        tx.set(db.collection("ping_requests").doc(requestId), {
          fromUid: uid,
          toUid: targetUid,
          venueId,
          venueSessionId: targetVenueSessionId,
          fromVenueSessionId: callerVenueSessionId, // caller's session for outbound scoping
          status: "matched",
          createdAt: FieldValue.serverTimestamp(),
          expiresAt: new Date(now.getTime() + PING_REQUEST_TTL_MS),
          respondedAt: FieldValue.serverTimestamp(),
        });

        // Create match doc (no session yet — verification pending)
        tx.set(db.collection("matches").doc(matchId), {
          userIds: [uid, targetUid].sort(),
          userA: [uid, targetUid].sort()[0],
          userB: [uid, targetUid].sort()[1],
          venueId,
          createdAt: FieldValue.serverTimestamp(),
          chatSessionId: null, // set when chat actually starts
          requiresVerification: true,
        });
        return;
      }

      // Both verified — create full match + chat session
      const sessionEnd = new Date(now.getTime() + SESSION_DURATION_MS);

      // Create match doc
      tx.set(db.collection("matches").doc(matchId), {
        userIds: [uid, targetUid].sort(),
        userA: [uid, targetUid].sort()[0],
        userB: [uid, targetUid].sort()[1],
        venueId,
        createdAt: FieldValue.serverTimestamp(),
        chatSessionId: sessionId,
        requiresVerification: false,
      });

      // Create chat session
      tx.set(db.collection("chat_sessions").doc(sessionId), {
        matchId,
        userIds: [uid, targetUid].sort(),
        venueId,
        state: "active",
        startedAt: FieldValue.serverTimestamp(),
        endsAt: sessionEnd,
        endedAt: null,
        extensionsCount: 0,
        extendedBy: [],
        warningSentAt: null,
      });

      // Set activeChatSessionId on both users
      tx.update(db.collection("users").doc(uid), {
        activeChatSessionId: sessionId,
      });
      tx.update(db.collection("users").doc(targetUid), {
        activeChatSessionId: sessionId,
      });

      // Mark inbound ping_request as matched
      tx.update(inboundDoc!.ref, {
        status: "matched",
        respondedAt: FieldValue.serverTimestamp(),
      });

      // Create outbound ping_request (also matched)
      tx.set(db.collection("ping_requests").doc(requestId), {
        fromUid: uid,
        toUid: targetUid,
        venueId,
        venueSessionId: targetVenueSessionId,
        fromVenueSessionId: callerVenueSessionId, // caller's session for outbound scoping
        status: "matched",
        createdAt: FieldValue.serverTimestamp(),
        expiresAt: new Date(now.getTime() + PING_REQUEST_TTL_MS),
        respondedAt: FieldValue.serverTimestamp(),
      });
    } else {
      // Not mutual — create pending ping_request scoped to target's venue session
      tx.set(db.collection("ping_requests").doc(requestId), {
        fromUid: uid,
        toUid: targetUid,
        venueId,
        venueSessionId: targetVenueSessionId, // TARGET's session id for priority queue scoping
        fromVenueSessionId: callerVenueSessionId, // caller's session for outbound scoping
        status: "pending",
        createdAt: FieldValue.serverTimestamp(),
        expiresAt: new Date(now.getTime() + PING_REQUEST_TTL_MS),
        respondedAt: null,
      });

      // Also record swipe in swipes collection to prevent re-showing
      tx.set(db.collection("swipes").doc(`${callerVenueSessionId}_${targetUid}`), {
        fromUid: uid,
        toUid: targetUid,
        venueSessionId: callerVenueSessionId,
        direction: "right",
        createdAt: FieldValue.serverTimestamp(),
      });
    }
  });

  // ── Push notifications ────────────────────────────────────────────────────
  if (isMutual && !requiresVerification) {
    const targetName = (target["displayName"] as string) || "Someone";
    const callerName = (caller["displayName"] as string) || "Someone";
    await sendPushToUsers(
      [uid, targetUid],
      "It's a ping! 💜",
      `${isMutual ? "You matched" : ""} — 20 minutes starting now.`,
      `clubping://chat/${sessionId}`
    );
    // Individual personalized pushes
    console.log(`[swipeRight] Mutual match: ${uid} <-> ${targetUid}, session=${sessionId}. Names: ${callerName}/${targetName}`);
  }

  if (isMutual && requiresVerification) {
    // Push verification prompt to any unverified user
    const unverifiedUids = [
      ...(!canChat(caller) ? [uid] : []),
      ...(!canChat(target) ? [targetUid] : []),
    ];
    await sendPushToUsers(
      unverifiedUids,
      "Almost there!",
      "Verify your identity to start chatting.",
      "clubping://verify"
    );
  }

  return {
    matched: isMutual && !requiresVerification,
    requiresVerification: isMutual && requiresVerification,
    ...(isMutual && !requiresVerification ? { sessionId, matchId } : {}),
    requestId,
  };
});
