// ─────────────────────────────────────────────────────────────────────────────
//  onUserCreate — Auth trigger
//  Spec: BACKEND_SPEC.md §5.1 / BUILD_GUIDE.md §12
//
//  Fires after Firebase Auth creates a new user.
//  Initializes users/{uid} with safe defaults.
//  Writes a signup_grant ledger row (pings = 10).
//
//  IMPORTANT: The Flutter client's _finish() will merge profile fields
//  (displayName, photo, gender, etc.) after this runs. We set defaults here
//  so the AppUser model never sees null fields.
// ─────────────────────────────────────────────────────────────────────────────

import { auth } from "firebase-functions/v1";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { v4 as uuidv4 } from "uuid";

export const onUserCreate = auth.user().onCreate(async (user) => {
  const db = getFirestore();
  const uid = user.uid;
  const now = FieldValue.serverTimestamp();

  // Determine auth method from provider data
  const providerId = user.providerData?.[0]?.providerId ?? "email";
  let authMethod = "email";
  if (providerId === "apple.com") authMethod = "apple";
  else if (providerId === "phone") authMethod = "phone";

  // Generate a referral code (6-char alphanumeric)
  const referralCode = uuidv4().replace(/-/g, "").slice(0, 6).toUpperCase();

  const userDoc = {
    uid,
    displayName: user.displayName ?? "",
    email: user.email ?? "",
    phone: user.phoneNumber ?? "",
    age: 0,
    dob: null,
    gender: "",
    pronouns: "they/them",
    orientation: "",
    showGender: false,
    showOrientation: false,
    bio: "",
    vibeTags: [],
    photoUrl: user.photoURL ?? "",
    interestedIn: "Everyone",
    ageRange: { min: 21, max: 35 },

    // Verification — never set by client
    verified: false,
    verificationSubmitted: false,
    verificationStatus: "unsubmitted",

    // Signup
    setupComplete: false,

    // Currency — granted here, never by client
    pings: 10,
    lastPingRefillAt: now,

    // Venue / presence
    currentVenueId: null,
    currentVenueSessionId: null,
    showOnRadar: true,

    // Session
    activeChatSessionId: null,

    // Push
    fcmTokens: [],

    // Referral
    referralCode,
    referredBy: null,
    referralPingsThisWeek: 0,

    // UI mode
    mode: "vibes",

    // Meta
    authMethod,
    createdAt: now,
  };

  const txnId = uuidv4();
  const batch = db.batch();

  // Initialize user document
  batch.set(db.collection("users").doc(uid), userDoc, { merge: true });

  // Signup grant ledger row (+10 pings)
  batch.set(db.collection("ping_transactions").doc(txnId), {
    uid,
    delta: 10,
    reason: "signup_grant",
    refId: null,
    productId: null,
    platform: null,
    receiptHash: null,
    createdAt: now,
  });

  // Write referral code lookup doc
  batch.set(db.collection("referrals").doc(referralCode), { uid });

  await batch.commit();

  console.log(`[onUserCreate] Initialized user ${uid} with 10 pings`);
});
