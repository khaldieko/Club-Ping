import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ping_transaction.dart';
import '../services/ping_service.dart';
import 'current_user_provider.dart';

// ─────────────────────────────────────────────────────────
//  Ping Riverpod providers
//  Spec: BUILD_GUIDE.md §9.4 / BACKEND_SPEC.md §5.4
//
//  pingBalanceProvider     → current_user_provider.dart
//  unlimitedUntilProvider  → current_user_provider.dart
//  hasUnlimitedProvider    → current_user_provider.dart
// ─────────────────────────────────────────────────────────

/// Real-time stream of the current user's ping transactions (newest first).
/// Re-subscribes when auth state changes.
final pingTransactionsProvider = StreamProvider<List<PingTransaction>>((ref) {
  ref.watch(authStateProvider);
  return PingService.watchTransactions();
});
