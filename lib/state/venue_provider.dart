import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/venue.dart';
import '../services/geofence_service.dart';
import '../services/venue_service.dart';
import 'current_user_provider.dart';

// ─────────────────────────────────────────────────────────
//  Venue Riverpod providers
//  Spec: BUILD_GUIDE.md §9.4 / BACKEND_SPEC.md §5
// ─────────────────────────────────────────────────────────

/// Live stream of all active venues, sorted by liveCount desc.
final venuesProvider = StreamProvider<List<VenueModel>>((ref) {
  return VenueService.watchVenues();
});

/// The venueId the user has explicitly selected in the UI.
/// Null means they haven't picked a venue this session yet.
final selectedVenueIdProvider = StateProvider<String?>((ref) => null);

/// The full VenueModel for the currently selected venue.
/// Null until the user selects one and venues have loaded.
final selectedVenueProvider = Provider<VenueModel?>((ref) {
  final venueId = ref.watch(selectedVenueIdProvider);
  if (venueId == null) return null;
  final venues = ref.watch(venuesProvider).value ?? [];
  try {
    return venues.firstWhere((v) => v.id == venueId);
  } catch (_) {
    return null;
  }
});

/// Drives a 30-second GPS heartbeat while the user is checked in.
/// Watching this provider (e.g. in MainShell) activates/deactivates
/// the timer automatically as currentVenueId goes non-null / null.
final heartbeatProvider = Provider.autoDispose<void>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || user.currentVenueId == null) return;

  final timer = Timer.periodic(const Duration(seconds: 30), (_) async {
    try {
      final pos = await GeofenceService.getCurrentPosition();
      if (pos != null) {
        await VenueService.heartbeat(lat: pos.latitude, lng: pos.longitude);
      }
    } catch (_) {
      // Fire-and-forget: a failed heartbeat won't crash the loop.
    }
  });

  ref.onDispose(timer.cancel);
});

/// The venue the current user is physically checked into,
/// derived from users/{uid}.currentVenueId + the venues stream.
final checkedInVenueProvider = Provider<VenueModel?>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || user.currentVenueId == null) return null;
  final venues = ref.watch(venuesProvider).value ?? [];
  try {
    return venues.firstWhere((v) => v.id == user.currentVenueId);
  } catch (_) {
    return null;
  }
});
