// ─────────────────────────────────────────────────────────────────────────────
//  swipeLeft — callable CF (free — no ping debit)
//  Spec: BACKEND_SPEC.md §5.5 / BUILD_GUIDE.md §12.5
//
//  Input:  { targetUid: string, venueId: string }
//  Output: { ok: boolean }
//
//  Records a pass. If there's an inbound pending ping_request from
//  the target to the caller, marks it as 'passed'.
//  Also writes a swipes doc so the profile is not re-shown this session.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

const SKIP_COOLDOWN_MS = 12 * 60 * 60 * 1000; // 12 hours

export const swipeLeft = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const { targetUid, venueId } = request.data as {
    targetUid: string;
    venueId: string;
  };

  if (!targetUid || !venueId) {
    throw new HttpsError("invalid-argument", "targetUid and venueId required.");
  }

  const db = getFirestore();

  // Get caller's venue session for swipe scoping
  const callerSnap = await db.collection("users").doc(uid).get();
  const callerVenueSessionId =
    (callerSnap.data()?.["currentVenueSessionId"] as string) ?? uid;

  // Check for inbound pending ping_request (target liked caller)
  const inboundSnap = await db
    .collection("ping_requests")
    .where("fromUid", "==", targetUid)
    .where("toUid", "==", uid)
    .where("status", "==", "pending")
    .limit(1)
    .get();

  const batch = db.batch();

  // Mark inbound request as passed so the sender sees the negative outcome
  if (!inboundSnap.empty) {
    batch.update(inboundSnap.docs[0].ref, {
      status: "passed",
      respondedAt: FieldValue.serverTimestamp(),
    });
  }

  // Record the left-swipe (prevents re-showing this session)
  batch.set(
    db.collection("swipes").doc(`${callerVenueSessionId}_${targetUid}`),
    {
      fromUid: uid,
      toUid: targetUid,
      venueSessionId: callerVenueSessionId,
      direction: "left",
      createdAt: FieldValue.serverTimestamp(),
    }
  );

  // 12-hour cooldown: hide the skipper (uid) from the skipped person's (targetUid) Discover
  batch.set(
    db.collection("swipe_cooldowns").doc(`${targetUid}_hidden_${uid}`),
    {
      hiddenFromUid: targetUid,  // the skipped person who cannot see the skipper
      hiddenUid: uid,             // the skipper who is hidden from targetUid's Discover
      expiresAt: new Date(Date.now() + SKIP_COOLDOWN_MS),
      createdAt: FieldValue.serverTimestamp(),
    }
  );

  await batch.commit();

  return { ok: true };
});
