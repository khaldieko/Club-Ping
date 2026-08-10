import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../models/venue.dart';

// ─────────────────────────────────────────────────────────
//  VenueService — Firestore reads + CF callables for venue presence
//  Spec: BUILD_GUIDE.md §9 / BACKEND_SPEC.md §5.3
//
//  All writes go through Cloud Functions. This service only
//  issues callable invocations and provides read streams.
// ─────────────────────────────────────────────────────────

class VenueService {
  static final _functions = FirebaseFunctions.instance;
  static final _db = FirebaseFirestore.instance;

  // ── CF callables ─────────────────────────────────────────

  /// Validates GPS server-side and checks the user in.
  /// Returns the venueSessionId on success.
  static Future<String> checkIn({
    required String venueId,
    required double lat,
    required double lng,
  }) async {
    final result = await _functions
        .httpsCallable('checkInToVenue')
        .call<Map<String, dynamic>>({'venueId': venueId, 'lat': lat, 'lng': lng});
    return result.data['venueSessionId'] as String;
  }

  /// Sends a ~30s heartbeat with current GPS position.
  /// Returns true if the server considers the user inside the radius.
  static Future<bool> heartbeat({
    required double lat,
    required double lng,
  }) async {
    final result = await _functions
        .httpsCallable('heartbeat')
        .call<Map<String, dynamic>>({'lat': lat, 'lng': lng});
    return (result.data['isInside'] as bool?) ?? false;
  }

  /// Manual leave. Removes presence + cancels pending pings for this session.
  static Future<void> leaveVenue() async {
    await _functions.httpsCallable('leaveVenue').call<void>(null);
  }

  /// Evicts all stale presence docs system-wide and recalculates liveCount.
  ///
  /// Mirrors the scheduled venuePresenceSweeper but runs on demand.
  /// Call this in debug mode / emulator to clean up stale docs from
  /// previous test sessions without waiting for the cron job.
  ///
  /// Returns a map with "evicted" and "venuesFixed" counts.
  static Future<Map<String, dynamic>> sweepPresenceNow() async {
    final result = await _functions
        .httpsCallable('sweepPresenceNow')
        .call<Map<String, dynamic>>(null);
    return Map<String, dynamic>.from(result.data as Map);
  }

  // ── Firestore reads ──────────────────────────────────────

  /// Real-time stream of active venues, ordered by liveCount descending.
  /// Active filtering is done client-side so documents without an explicit
  /// `active` field are treated as active (matches VenueModel default).
  static Stream<List<VenueModel>> watchVenues() {
    return _db
        .collection('venues')
        .snapshots()
        .map((snap) {
      final venues = snap.docs
          .map((doc) => VenueModel.fromFirestore(doc))
          .where((v) => v.active)
          .toList();
      venues.sort((a, b) => b.liveCount.compareTo(a.liveCount));
      return venues;
    });
  }

  /// Fetches a single venue by id (one-shot).
  static Future<VenueModel?> fetchVenue(String venueId) async {
    final snap = await _db.collection('venues').doc(venueId).get();
    if (!snap.exists) return null;
    return VenueModel.fromFirestore(snap);
  }
}
