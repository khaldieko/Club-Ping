import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────
//  VenueModel — maps to venues/{venueId} in Firestore
//  Spec: BUILD_GUIDE.md §11.2 / BACKEND_SPEC.md §4.2
//
//  Named VenueModel to avoid collision with the legacy Venue
//  class in models.dart during the migration period.
// ─────────────────────────────────────────────────────────

class VenueModel {
  final String id;
  final String name;
  final String neighborhood;
  final double lat;
  final double lng;
  final int radiusMeters;
  final int liveCount;
  final bool active;
  final String timezone;
  final int minAge;
  final DateTime? createdAt;

  const VenueModel({
    required this.id,
    required this.name,
    required this.neighborhood,
    required this.lat,
    required this.lng,
    this.radiusMeters = 100,
    this.liveCount = 0,
    this.active = true,
    this.timezone = 'America/Chicago',
    this.minAge = 18,
    this.createdAt,
  });

  factory VenueModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return VenueModel(
      id: doc.id,
      name: d['name']?.toString() ?? '',
      neighborhood: d['neighborhood']?.toString() ?? '',
      lat: _toDouble(d['lat']),
      lng: _toDouble(d['lng']),
      radiusMeters: _toInt(d['radiusMeters'], 100),
      liveCount: _toInt(d['liveCount'], 0),
      active: d['active'] as bool? ?? true,
      timezone: d['timezone']?.toString() ?? 'America/Chicago',
      minAge: _toInt(d['minAge'], 18),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  static double _toDouble(dynamic v, [double fallback = 0.0]) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'neighborhood': neighborhood,
    'lat': lat,
    'lng': lng,
    'radiusMeters': radiusMeters,
    'liveCount': liveCount,
    'active': active,
    'timezone': timezone,
    'minAge': minAge,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
  };

  VenueModel copyWith({int? liveCount}) => VenueModel(
    id: id,
    name: name,
    neighborhood: neighborhood,
    lat: lat,
    lng: lng,
    radiusMeters: radiusMeters,
    liveCount: liveCount ?? this.liveCount,
    active: active,
    timezone: timezone,
    minAge: minAge,
    createdAt: createdAt,
  );
}
