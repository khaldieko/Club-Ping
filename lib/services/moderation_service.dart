import 'package:cloud_functions/cloud_functions.dart';

// ─────────────────────────────────────────────────────────
//  ModerationService — Phase 9
//  Thin callable wrappers for blockUser / unblockUser / reportUser.
//  All writes are server-side only — clients never write to
//  the blocks or reports collections directly.
// ─────────────────────────────────────────────────────────

enum ReportReason {
  harassment,
  inappropriateContent,
  spam,
  fakeProfile,
  underage,
  other;

  String get value {
    switch (this) {
      case harassment:           return 'harassment';
      case inappropriateContent: return 'inappropriate_content';
      case spam:                 return 'spam';
      case fakeProfile:          return 'fake_profile';
      case underage:             return 'underage';
      case other:                return 'other';
    }
  }

  String get label {
    switch (this) {
      case harassment:           return 'Harassment or abuse';
      case inappropriateContent: return 'Inappropriate content';
      case spam:                 return 'Spam or bot';
      case fakeProfile:          return 'Fake profile';
      case underage:             return 'Appears underage';
      case other:                return 'Other';
    }
  }
}

class ModerationService {
  ModerationService._();

  static final _functions = FirebaseFunctions.instance;

  // ── Block ─────────────────────────────────────────────────

  /// Blocks [targetUid]. Force-ends any active session between caller and target.
  static Future<void> blockUser(String targetUid) async {
    await _functions
        .httpsCallable('blockUser')
        .call<Map<String, dynamic>>({'targetUid': targetUid});
  }

  // ── Unblock ───────────────────────────────────────────────

  /// Removes the block on [targetUid]. Idempotent.
  static Future<void> unblockUser(String targetUid) async {
    await _functions
        .httpsCallable('unblockUser')
        .call<Map<String, dynamic>>({'targetUid': targetUid});
  }

  // ── Report ────────────────────────────────────────────────

  /// Reports [targetUid] for [reason]. Ends any active session (does NOT block).
  /// Returns the server-generated reportId.
  static Future<String> reportUser({
    required String targetUid,
    required ReportReason reason,
    String? context,
  }) async {
    final result = await _functions
        .httpsCallable('reportUser')
        .call<Map<String, dynamic>>({
      'targetUid': targetUid,
      'reason':    reason.value,
      if (context != null && context.isNotEmpty) 'context': context,
    });
    return (result.data['reportId'] as String?) ?? '';
  }
}
