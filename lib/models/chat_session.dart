import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────
//  ChatSession — maps to chat_sessions/{sessionId}
//  Spec: BUILD_GUIDE.md §11.6 / BACKEND_SPEC.md §4.6
//
//  State machine:
//    active → ended_timeout | ended_manual | ended_block
//  Extensions keep state = 'active'; extensionsCount > 0 signals extended.
//  Server is the source of truth for endsAt.
// ─────────────────────────────────────────────────────────

enum ChatSessionState { active, endedTimeout, endedManual, endedBlock }

class ChatSession {
  final String id;
  final String matchId;
  final List<String> userIds; // sorted
  final String venueId;
  final ChatSessionState state;
  final DateTime startedAt;
  final DateTime endsAt;
  final DateTime? endedAt;
  final int extensionsCount;
  final List<String> extendedBy;
  final DateTime? warningSentAt;

  const ChatSession({
    required this.id,
    required this.matchId,
    required this.userIds,
    required this.venueId,
    required this.state,
    required this.startedAt,
    required this.endsAt,
    this.endedAt,
    this.extensionsCount = 0,
    this.extendedBy = const [],
    this.warningSentAt,
  });

  /// True only when the session state is active AND endsAt is still in the future.
  /// This prevents a timed-out session (state still "active" because the scheduled
  /// expirer didn't run) from blocking Discover or keeping the Ping tab open.
  bool get isActive => state == ChatSessionState.active && endsAt.isAfter(DateTime.now());

  bool get isEnded => state != ChatSessionState.active;

  Duration get remaining {
    final diff = endsAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get warningZone => remaining.inSeconds <= 120;

  String otherUid(String myUid) =>
      userIds.firstWhere((id) => id != myUid, orElse: () => '');

  static ChatSessionState _parseState(String? s) {
    switch (s) {
      case 'ended_timeout': return ChatSessionState.endedTimeout;
      case 'ended_manual':  return ChatSessionState.endedManual;
      case 'ended_block':   return ChatSessionState.endedBlock;
      default:              return ChatSessionState.active;
    }
  }

  factory ChatSession.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return ChatSession(
      id: doc.id,
      matchId: d['matchId'] as String? ?? '',
      userIds: List<String>.from(d['userIds'] as List),
      venueId: d['venueId'] as String? ?? '',
      state: _parseState(d['state'] as String?),
      startedAt: (d['startedAt'] as Timestamp).toDate(),
      endsAt: (d['endsAt'] as Timestamp).toDate(),
      endedAt: (d['endedAt'] as Timestamp?)?.toDate(),
      extensionsCount: (d['extensionsCount'] as num?)?.toInt() ?? 0,
      extendedBy: List<String>.from(d['extendedBy'] as List? ?? []),
      warningSentAt: (d['warningSentAt'] as Timestamp?)?.toDate(),
    );
  }
}
