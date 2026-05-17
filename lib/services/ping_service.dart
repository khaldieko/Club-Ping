import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/ping_transaction.dart';

// ─────────────────────────────────────────────────────────
//  PingService — callable wrappers + ledger stream
//  Spec: BUILD_GUIDE.md §9.3 / BACKEND_SPEC.md §5.4
//
//  All pings mutations happen in Cloud Functions.
//  This service issues callable invocations and provides
//  read-only streams for the UI.
// ─────────────────────────────────────────────────────────

class PingService {
  static final _functions = FirebaseFunctions.instance;
  static final _db = FirebaseFirestore.instance;

  // ── CF callables ─────────────────────────────────────────

  /// Validates an IAP receipt and credits pings (or sets unlimitedUntil).
  ///
  /// [platform]: 'ios' | 'android'
  /// [productId]: e.g. 'pings_10', 'pings_60', 'unlimited_24h'
  /// [receipt]: the raw receipt token from StoreKit / Play Billing.
  ///            Phase 4: pass a unique stub string for dev testing.
  ///            Phase 8: pass the real purchase token.
  ///
  /// Returns { pings: int, unlimitedUntil?: DateTime }.
  static Future<PurchaseResult> validatePurchase({
    required String productId,
    required String receipt,
  }) async {
    final platform = Platform.isIOS ? 'ios' : 'android';
    final result = await _functions
        .httpsCallable('validatePingPurchase')
        .call<Map<String, dynamic>>({
      'platform': platform,
      'productId': productId,
      'receipt': receipt,
    });

    final data = result.data;
    return PurchaseResult(
      pings: (data['pings'] as num?)?.toInt() ?? 0,
      unlimitedUntil: data['unlimitedUntil'] != null
          ? DateTime.parse(data['unlimitedUntil'] as String)
          : null,
    );
  }

  // ── Firestore streams ─────────────────────────────────────

  /// Real-time stream of the current user's ping_transactions,
  /// ordered newest-first. Limit 50 for the ledger UI.
  static Stream<List<PingTransaction>> watchTransactions({int limit = 50}) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Stream.empty();

    return _db
        .collection('ping_transactions')
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PingTransaction.fromFirestore(doc))
            .toList());
  }
}

/// Result from validatePingPurchase CF.
class PurchaseResult {
  final int pings;
  final DateTime? unlimitedUntil;

  const PurchaseResult({required this.pings, this.unlimitedUntil});
}
