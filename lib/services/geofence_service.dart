import 'package:geolocator/geolocator.dart';

class GeofenceService {
  // ── Set these to your target club's real GPS coordinates ──
  static const double _clubLat = 33.2133149;
  static const double _clubLng = -96.6298666;
  static const double _radiusMeters = 100;  // 100m radius = roughly inside the venue

  /// Returns true if the user is physically inside the club radius.
  static Future<bool> isInsideClub() async {
    // 1. Check/request permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }

    // 2. Get current position
    final Position pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    // 3. Calculate distance from club center
    final double distance = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      _clubLat,
      _clubLng,
    );

    return distance <= _radiusMeters;
  }
}