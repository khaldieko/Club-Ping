import 'package:geolocator/geolocator.dart';
import '../models/venue.dart';

// ─────────────────────────────────────────────────────────
//  GeofenceService — GPS permission + distance helpers
//  Spec: BUILD_GUIDE.md §9.3 / BACKEND_SPEC.md §5.4
//
//  Client-side check only (for UX state: show venue picker,
//  show "you're outside" banner, etc.).
//  Server-side validation happens in checkInToVenue and
//  heartbeat Cloud Functions — never trust the client alone.
// ─────────────────────────────────────────────────────────

class GeofenceService {
  /// Requests location permission if not already granted.
  /// Returns true if permission is sufficient to get position.
  static Future<bool> ensurePermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission != LocationPermission.denied &&
        permission != LocationPermission.deniedForever;
  }

  /// Returns the current device position, or null if permission denied.
  static Future<Position?> getCurrentPosition() async {
    if (!await ensurePermission()) return null;
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  /// Returns true if the device is inside [venue]'s radius.
  /// Reads real lat/lng/radiusMeters from the VenueModel.
  static Future<bool> isInsideVenue(VenueModel venue) async {
    final pos = await getCurrentPosition();
    if (pos == null) return false;
    final distance = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      venue.lat,
      venue.lng,
    );
    return distance <= venue.radiusMeters;
  }

  /// Computes distance in metres from the current position to [venue].
  /// Returns null if permission is denied.
  static Future<double?> distanceTo(VenueModel venue) async {
    final pos = await getCurrentPosition();
    if (pos == null) return null;
    return Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      venue.lat,
      venue.lng,
    );
  }
}
