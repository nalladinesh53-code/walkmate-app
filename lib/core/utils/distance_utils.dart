import 'dart:math' as math;

class DistanceUtils {
  DistanceUtils._();

  static const double _earthRadiusMeters = 6371000.0;

  static double haversineMeters(
      double lat1,
      double lon1,
      double lat2,
      double lon2,
      ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final lat1Rad = _toRadians(lat1);
    final lat2Rad = _toRadians(lat2);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1Rad) *
            math.cos(lat2Rad) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return _earthRadiusMeters * c;
  }

  static double _toRadians(double degrees) {
    return degrees * math.pi / 180.0;
  }

  static bool isValidPoint({
    required double distanceM,
    required Duration elapsed,
    double maxSpeedKmh = 15.0,
    double maxJumpM = 50.0,
  }) {
    if (distanceM > maxJumpM && elapsed.inSeconds < 2) {
      return false;
    }

    if (elapsed.inSeconds > 0) {
      final hours = elapsed.inSeconds / 3600.0;
      final speedKmh = (distanceM / 1000.0) / hours;

      if (speedKmh > maxSpeedKmh) {
        return false;
      }
    }

    return true;
  }
}