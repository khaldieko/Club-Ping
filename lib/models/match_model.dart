import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────
//  MatchModel — maps to matches/{matchId}
//  Spec: BUILD_GUIDE.md §11.5 / BACKEND_SPEC.md §4.5
//
//  Created atomically by swipeRight CF on mutual like.
//  Permanent (not deleted when session ends — kept for analytics).
//  Named MatchModel to avoid collision with the legacy Match class.
// ─────────────────────────────────────────────────────────

class MatchModel {
  final String id;
  final List<String> userIds; // sorted alphabetically
  final String userA;
  final String userB;
  final String venueId;
  final DateTime createdAt;
  final String chatSessionId;

  const MatchModel({
    required this.id,
    required this.userIds,
    required this.userA,
    required this.userB,
    required this.venueId,
    required this.createdAt,
    required this.chatSessionId,
  });

  String otherUid(String myUid) => userA == myUid ? userB : userA;

  factory MatchModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return MatchModel(
      id: doc.id,
      userIds: List<String>.from(d['userIds'] as List),
      userA: d['userA'] as String,
      userB: d['userB'] as String,
      venueId: d['venueId'] as String,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      chatSessionId: d['chatSessionId'] as String,
    );
  }
}
