import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────
//  VenuePresence — maps to venue_presence/{venueId}/users/{uid}
//  Spec: BUILD_GUIDE.md §11.3 / BACKEND_SPEC.md §4.3
//
//  Written by checkInToVenue CF; updated by heartbeat CF;
//  deleted by leaveVenue CF or venuePresenceSweeper CF.
// ─────────────────────────────────────────────────────────

class VenuePresence {
  final String uid;
  final DateTime checkedInAt;
  final DateTime lastSeenAt;
  final double lastLat;
  final double lastLng;
  final String venueSessionId;
  final DateTime? outsideRadiusSince; // null = user is inside
  final bool showOnRadar;

  const VenuePresence({
    required this.uid,
    required this.checkedInAt,
    required this.lastSeenAt,
    required this.lastLat,
    required this.lastLng,
    required this.venueSessionId,
    this.outsideRadiusSince,
    required this.showOnRadar,
  });

  bool get isOutside => outsideRadiusSince != null;

  Duration get timeOutside => isOutside
      ? DateTime.now().difference(outsideRadiusSince!)
      : Duration.zero;

  // Per spec §4.5: 10-minute grace before eviction.
  bool get gracePeriodExpired =>
      isOutside && timeOutside.inMinutes >= 10;

  factory VenuePresence.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return VenuePresence(
      uid: d['uid'] as String? ?? doc.id,
      checkedInAt: (d['checkedInAt'] as Timestamp).toDate(),
      lastSeenAt: (d['lastSeenAt'] as Timestamp).toDate(),
      lastLat: (d['lastLat'] as num?)?.toDouble() ?? 0.0,
      lastLng: (d['lastLng'] as num?)?.toDouble() ?? 0.0,
      venueSessionId: d['venueSessionId'] as String? ?? '',
      outsideRadiusSince: (d['outsideRadiusSince'] as Timestamp?)?.toDate(),
      showOnRadar: d['showOnRadar'] as bool? ?? true,
    );
  }
}
