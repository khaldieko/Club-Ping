// ─────────────────────────────────────────────────────────────────────────────
//  grantPingRefill — scheduled CF (every 1h)
//  Spec: BACKEND_SPEC.md §5.4 / BUILD_GUIDE.md §12.4
//
//  Tops up every user with pings < 10 whose lastPingRefillAt is
//  older than 6 hours to exactly 10 pings.
//
//  "Purchased pings are never reset" — if a user has 15 pings from
//  an IAP, this function never runs for them (pings >= 10 filter).
//
//  Idempotency: uses a Firestore transaction per user so a double-
//  scheduled invocation can't double-credit.
// ─────────────────────────────────────────────────────────────────────────────

import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { v4 as uuidv4 } from "uuid";

const REFILL_INTERVAL_MS = 6 * 60 * 60 * 1000; // 6 hours
const REFILL_CAP = 10;

export const grantPingRefill = onSchedule("every 1 hours", async () => {
  const db = getFirestore();
  const cutoff = new Date(Date.now() - REFILL_INTERVAL_MS);

  // Only fetch users who need a refill — index on (pings, lastPingRefillAt)
  const usersSnap = await db
    .collection("users")
    .where("pings", "<", REFILL_CAP)
    .where("lastPingRefillAt", "<=", cutoff)
    .get();

  if (usersSnap.empty) {
    console.log("[grantPingRefill] No users need refill.");
    return;
  }

  console.log(`[grantPingRefill] Refilling ${usersSnap.size} users.`);

  const refills = usersSnap.docs.map(async (userDoc) => {
    const uid = userDoc.id;
    const txnId = uuidv4();
    const now = new Date();

    try {
      await db.runTransaction(async (tx) => {
        // Re-read inside transaction to prevent races
        const freshSnap = await tx.get(db.collection("users").doc(uid));
        const pings = (freshSnap.data()?.["pings"] as number) ?? 0;
        const lastRefillAt = (freshSnap.data()?.["lastPingRefillAt"] as FirebaseFirestore.Timestamp)?.toDate();

        // Double-check conditions inside transaction
        const tooSoon = lastRefillAt && (now.getTime() - lastRefillAt.getTime()) < REFILL_INTERVAL_MS;
        if (pings >= REFILL_CAP || tooSoon) return; // Already refilled or raced

        // Top up to cap and write ledger row
        tx.update(db.collection("users").doc(uid), {
          pings: REFILL_CAP,
          lastPingRefillAt: FieldValue.serverTimestamp(),
        });

        tx.set(db.collection("ping_transactions").doc(txnId), {
          uid,
          delta: REFILL_CAP - pings,
          reason: "refill",
          refId: null,
          productId: null,
          platform: null,
          receiptHash: null,
          createdAt: FieldValue.serverTimestamp(),
        });
      });
    } catch (err) {
      console.error(`[grantPingRefill] Failed for uid=${uid}:`, err);
    }
  });

  await Promise.allSettled(refills);
  console.log("[grantPingRefill] Done.");
});
