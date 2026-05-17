import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────
//  PingTransaction — maps to ping_transactions/{txnId}
//  Spec: BUILD_GUIDE.md §11.10 / BACKEND_SPEC.md §4.10
//
//  Append-only ledger. users.pings is the denormalized cache;
//  this is the source of truth.
//  Client can READ own rows. All writes are Cloud Functions.
// ─────────────────────────────────────────────────────────

enum PingTransactionReason {
  signupGrant,
  refill,
  swipe,
  extendChat,
  purchase,
  refund,
  referral,
}

class PingTransaction {
  final String id;
  final String uid;
  final int delta; // positive = credit, negative = debit
  final PingTransactionReason reason;
  final String? refId; // related ping_request / chat_session / IAP receipt
  final String? productId; // IAP product id (e.g. 'pings_50')
  final String? platform; // 'ios' | 'android'
  final String? receiptHash; // IAP idempotency key
  final DateTime createdAt;

  const PingTransaction({
    required this.id,
    required this.uid,
    required this.delta,
    required this.reason,
    this.refId,
    this.productId,
    this.platform,
    this.receiptHash,
    required this.createdAt,
  });

  bool get isCredit => delta > 0;
  bool get isDebit => delta < 0;

  static PingTransactionReason _parseReason(String? s) {
    switch (s) {
      case 'signup_grant': return PingTransactionReason.signupGrant;
      case 'refill':       return PingTransactionReason.refill;
      case 'swipe':        return PingTransactionReason.swipe;
      case 'extend_chat':  return PingTransactionReason.extendChat;
      case 'purchase':     return PingTransactionReason.purchase;
      case 'refund':       return PingTransactionReason.refund;
      case 'referral':     return PingTransactionReason.referral;
      default:             return PingTransactionReason.refill;
    }
  }

  factory PingTransaction.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return PingTransaction(
      id: doc.id,
      uid: d['uid'] as String,
      delta: (d['delta'] as num).toInt(),
      reason: _parseReason(d['reason'] as String?),
      refId: d['refId'] as String?,
      productId: d['productId'] as String?,
      platform: d['platform'] as String?,
      receiptHash: d['receiptHash'] as String?,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
    );
  }
}
