// ─────────────────────────────────────────────────────────────────────────────
//  debitPing — internal helper (NOT exported from index.ts)
//  Spec: BACKEND_SPEC.md §5.5 (swipeRight), §5.6 (extendChatSession)
//
//  Used by swipeRight and extendChatSession to atomically debit 1 ping
//  and write the ledger row inside a Firestore transaction.
//
//  Respects unlimitedUntil: if the user has an active unlimited pass,
//  the ping is not consumed (delta = 0).
//
//  IMPORTANT: This function must be called INSIDE an existing Firestore
//  transaction (tx) so the debit is atomic with the rest of the operation.
// ─────────────────────────────────────────────────────────────────────────────

import {
  Firestore,
  Transaction,
  FieldValue,
  Timestamp,
} from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/v2/https";
import { v4 as uuidv4 } from "uuid";

export type PingDebitReason = "swipe" | "extend_chat";

interface DebitPingArgs {
  db: Firestore;
  tx: Transaction;
  uid: string;
  reason: PingDebitReason;
  refId: string | null;
}

interface DebitPingResult {
  newBalance: number;
  consumed: boolean; // false when unlimited pass is active
}

/**
 * Debits 1 ping from the user inside an existing Firestore transaction.
 * Throws if the user has insufficient balance (and no unlimited pass).
 * Returns the new balance and whether a ping was actually consumed.
 */
export async function debitPing(args: DebitPingArgs): Promise<DebitPingResult> {
  const { db, tx, uid, reason, refId } = args;

  const userRef = db.collection("users").doc(uid);
  const userSnap = await tx.get(userRef);

  if (!userSnap.exists) {
    throw new Error(`debitPing: user ${uid} not found`);
  }

  const userData = userSnap.data()!;
  const currentPings: number = (userData["pings"] as number) ?? 0;

  // Check unlimited pass
  const unlimitedUntil = (
    userData["unlimitedUntil"] as Timestamp | null
  )?.toDate();
  const hasUnlimited = unlimitedUntil != null && unlimitedUntil > new Date();

  if (!hasUnlimited && currentPings < 1) {
    throw new HttpsError("resource-exhausted", "Insufficient pings");
  }

  const txnId = uuidv4();
  const delta = hasUnlimited ? 0 : -1;
  const newBalance = hasUnlimited ? currentPings : currentPings - 1;

  if (!hasUnlimited) {
    tx.update(userRef, {
      pings: FieldValue.increment(-1),
    });
  }

  tx.set(db.collection("ping_transactions").doc(txnId), {
    uid,
    delta,
    reason,
    refId,
    productId: null,
    platform: null,
    receiptHash: null,
    createdAt: FieldValue.serverTimestamp(),
  });

  return { newBalance, consumed: !hasUnlimited };
}
