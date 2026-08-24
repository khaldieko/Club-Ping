// ─────────────────────────────────────────────────────────────────────────────
//  validatePingPurchase — callable CF  (Phase 8: real IAP verification)
//  Spec: BACKEND_SPEC.md §5.4 / BUILD_GUIDE.md §12.4 §15
//
//  Input:  { platform: 'ios'|'android', productId: string, receipt: string }
//  Output: { pings: number, unlimitedUntil?: string (ISO) }
//
//  Flow:
//    1. Validate input + auth
//    2. Idempotency check (uid + receiptHash)  →  return cached result if duplicate
//    3. Verify receipt with Apple / Google server-side
//    4. Firestore transaction: credit pings (or set unlimitedUntil) + write ping_transactions row
//
//  Product catalogue (BUILD_GUIDE.md §15):
//    pings_10 / com.clubping.pings.10        → +10 pings   ($1.99)
//    pings_60 / com.clubping.pings.60        → +60 pings   ($9.99)
//    unlimited_24h / com.clubping.unlimited.24h → unlimitedUntil = +24h
//
//  Secrets (stored in Firebase Secret Manager):
//    APPLE_SHARED_SECRET           — App Store Connect app-specific shared secret
//    GOOGLE_PLAY_SERVICE_ACCOUNT   — Google service account JSON (stringified)
//
//  Non-secret configuration (set via Firebase CLI params or environment):
//    APPLE_BUNDLE_ID               — default: com.clubping.app
//    GOOGLE_PACKAGE_NAME           — default: com.clubping.app
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError }         from "firebase-functions/v2/https";
import { defineSecret, defineString } from "firebase-functions/params";
import { getFirestore, FieldValue }   from "firebase-admin/firestore";
import { createHash }                 from "crypto";
import { v4 as uuidv4 }              from "uuid";
import { verifyAppleReceipt }        from "../utils/appleIap";
import { verifyGooglePurchase }      from "../utils/googleIap";

// ── Secrets ──────────────────────────────────────────────────────────────────
const appleSharedSecret        = defineSecret("APPLE_SHARED_SECRET");
const googlePlayServiceAccount = defineSecret("GOOGLE_PLAY_SERVICE_ACCOUNT");

// ── Params (non-secret) ──────────────────────────────────────────────────────
const googlePackageName = defineString("GOOGLE_PACKAGE_NAME", { default: "com.clubping.app" });

// ── SKU catalogue ─────────────────────────────────────────────────────────────
const PRODUCT_DELTAS: Record<string, number> = {
  "pings_10":                   10,
  "com.clubping.pings.10":      10,
  "pings_60":                   60,
  "com.clubping.pings.60":      60,
  "unlimited_24h":               0,
  "com.clubping.unlimited.24h":  0,
};

const UNLIMITED_SKUS = new Set([
  "unlimited_24h",
  "com.clubping.unlimited.24h",
]);

const UNLIMITED_DURATION_MS = 24 * 60 * 60 * 1000;

// ── Callable CF ───────────────────────────────────────────────────────────────
export const validatePingPurchase = onCall(
  { secrets: [appleSharedSecret, googlePlayServiceAccount] },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

    const { platform, productId, receipt } = request.data as {
      platform:  string;
      productId: string;
      receipt:   string;
    };

    // ── Input validation ────────────────────────────────────────────────────
    if (!platform || !productId || !receipt) {
      throw new HttpsError(
        "invalid-argument",
        "platform, productId, and receipt are required."
      );
    }

    // Debug receipts (emulator / kDebugMode) bypass StoreKit/Play verification.
    // Format: 'debug_<productId>_<timestamp>'
    const isDebugReceipt = receipt.startsWith("debug_");

    if (!isDebugReceipt && !["ios", "android"].includes(platform)) {
      throw new HttpsError("invalid-argument", "platform must be 'ios' or 'android'.");
    }
    if (!(productId in PRODUCT_DELTAS)) {
      throw new HttpsError("invalid-argument", `Unknown productId: ${productId}`);
    }

    // ── Idempotency key ─────────────────────────────────────────────────────
    const receiptHash = createHash("sha256")
      .update(`${platform}:${uid}:${receipt}`)
      .digest("hex");

    const db = getFirestore();

    // ── Idempotency check ───────────────────────────────────────────────────
    const existing = await db
      .collection("ping_transactions")
      .where("uid",         "==", uid)
      .where("receiptHash", "==", receiptHash)
      .limit(1)
      .get();

    if (!existing.empty) {
      // Already processed — return current balance without double-crediting
      const userSnap   = await db.collection("users").doc(uid).get();
      const userData   = userSnap.data() ?? {};
      const unlimitedUntilTs = userData["unlimitedUntil"] as
        FirebaseFirestore.Timestamp | null;
      return {
        pings:        (userData["pings"] as number) ?? 0,
        ...(unlimitedUntilTs
          ? { unlimitedUntil: unlimitedUntilTs.toDate().toISOString() }
          : {}),
      };
    }

    // ── Server-side receipt verification ────────────────────────────────────
    // Skipped for debug receipts (emulator / simulator testing).
    if (!isDebugReceipt) {
      try {
        if (platform === "ios") {
          await verifyAppleReceipt(
            receipt,
            appleSharedSecret.value(),
            productId
          );
        } else {
          await verifyGooglePurchase(
            googlePackageName.value(),
            productId,
            receipt,
            googlePlayServiceAccount.value()
          );
        }
      } catch (err: unknown) {
        const msg = err instanceof Error ? err.message : String(err);
        console.error(`[validatePingPurchase] Receipt verification failed: ${msg}`);
        throw new HttpsError(
          "failed-precondition",
          "Receipt verification failed. Please try again or contact support."
        );
      }
    } else {
      console.log(`[validatePingPurchase] Debug receipt detected — skipping store verification`);
    }

    // ── Credit pings (Firestore transaction) ────────────────────────────────
    const delta      = PRODUCT_DELTAS[productId];
    const isUnlimited = UNLIMITED_SKUS.has(productId);
    const now        = new Date();
    const txnId      = uuidv4();

    let newPings:       number;
    let unlimitedUntil: Date | undefined;

    await db.runTransaction(async (tx) => {
      const userRef  = db.collection("users").doc(uid);
      const userSnap = await tx.get(userRef);
      const userData = userSnap.data() ?? {};
      const currentPings = (userData["pings"] as number) ?? 0;

      if (isUnlimited) {
        unlimitedUntil = new Date(now.getTime() + UNLIMITED_DURATION_MS);
        newPings = currentPings; // balance unchanged for unlimited SKU

        tx.update(userRef, { unlimitedUntil });

        tx.set(db.collection("ping_transactions").doc(txnId), {
          uid,
          delta:      0,
          reason:     "purchase",
          refId:      null,
          productId,
          platform,
          receiptHash,
          createdAt:  FieldValue.serverTimestamp(),
        });
      } else {
        newPings = currentPings + delta;

        tx.update(userRef, { pings: FieldValue.increment(delta) });

        tx.set(db.collection("ping_transactions").doc(txnId), {
          uid,
          delta,
          reason:     "purchase",
          refId:      null,
          productId,
          platform,
          receiptHash,
          createdAt:  FieldValue.serverTimestamp(),
        });
      }
    });

    console.log(
      `[validatePingPurchase] uid=${uid} product=${productId} platform=${platform} ` +
      `${isUnlimited ? `unlimitedUntil=${unlimitedUntil!.toISOString()}` : `newPings=${newPings!}`}`
    );

    return {
      pings: newPings!,
      ...(unlimitedUntil ? { unlimitedUntil: unlimitedUntil.toISOString() } : {}),
    };
  }
);
