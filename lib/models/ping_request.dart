import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────
//  PingRequest — maps to ping_requests/{requestId}
//  Spec: BUILD_GUIDE.md §11.4 / BACKEND_SPEC.md §4.4
//
//  Created by the swipeRight CF.
//  Never written by the client.
// ─────────────────────────────────────────────────────────

enum PingRequestStatus { pending, matched, passed, expired, cancelled }

class PingRequest {
  final String id;
  final String fromUid;
  final String toUid;
  final String venueId;
  final String venueSessionId; // recipient's venue session — scopes the queue
  final PingRequestStatus status;
  final DateTime createdAt;
  final DateTime expiresAt; // createdAt + 6h
  final DateTime? respondedAt;

  const PingRequest({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.venueId,
    required this.venueSessionId,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.respondedAt,
  });

  bool get isPending => status == PingRequestStatus.pending;
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  static PingRequestStatus _parseStatus(String? s) {
    switch (s) {
      case 'matched':   return PingRequestStatus.matched;
      case 'passed':    return PingRequestStatus.passed;
      case 'expired':   return PingRequestStatus.expired;
      case 'cancelled': return PingRequestStatus.cancelled;
      default:          return PingRequestStatus.pending;
    }
  }

  factory PingRequest.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return PingRequest(
      id: doc.id,
      fromUid: d['fromUid'] as String,
      toUid: d['toUid'] as String,
      venueId: d['venueId'] as String,
      venueSessionId: d['venueSessionId'] as String? ?? '',
      status: _parseStatus(d['status'] as String?),
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      expiresAt: (d['expiresAt'] as Timestamp).toDate(),
      respondedAt: (d['respondedAt'] as Timestamp?)?.toDate(),
    );
  }
}
