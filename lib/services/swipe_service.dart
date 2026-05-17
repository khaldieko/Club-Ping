import 'package:cloud_functions/cloud_functions.dart';

// ─────────────────────────────────────────────────────────
//  SwipeService
//  Spec: BUILD_GUIDE.md §12.5 / BACKEND_SPEC.md §5.5
//
//  Thin wrappers around the swipeRight / swipeLeft callables.
//  All trusted logic (ping debit, match creation) is server-side.
// ─────────────────────────────────────────────────────────

class SwipeResult {
  final bool matched;
  final bool requiresVerification;
  final String? sessionId;
  final String? matchId;
  final String? requestId;

  const SwipeResult({
    required this.matched,
    this.requiresVerification = false,
    this.sessionId,
    this.matchId,
    this.requestId,
  });

  factory SwipeResult.fromMap(Map<String, dynamic> data) {
    return SwipeResult(
      matched: data['matched'] as bool? ?? false,
      requiresVerification: data['requiresVerification'] as bool? ?? false,
      sessionId: data['sessionId'] as String?,
      matchId: data['matchId'] as String?,
      requestId: data['requestId'] as String?,
    );
  }
}

class SwipeService {
  static final _functions = FirebaseFunctions.instance;

  /// Swipe right on [targetUid] at [venueId].
  /// Debits 1 ping server-side. Throws [FirebaseFunctionsException] on error.
  static Future<SwipeResult> swipeRight({
    required String targetUid,
    required String venueId,
  }) async {
    final callable = _functions.httpsCallable('swipeRight');
    final result = await callable.call<Map<String, dynamic>>({
      'targetUid': targetUid,
      'venueId': venueId,
    });
    return SwipeResult.fromMap(Map<String, dynamic>.from(result.data));
  }

  /// Swipe left (pass) on [targetUid] at [venueId]. Free — no ping debit.
  static Future<void> swipeLeft({
    required String targetUid,
    required String venueId,
  }) async {
    final callable = _functions.httpsCallable('swipeLeft');
    await callable.call<void>({
      'targetUid': targetUid,
      'venueId': venueId,
    });
  }
}
