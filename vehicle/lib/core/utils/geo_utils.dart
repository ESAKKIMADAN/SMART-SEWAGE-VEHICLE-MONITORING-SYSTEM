import 'dart:math' as math;

/// Geographic distance, bearing, and geofence helpers using Haversine formula.
class GeoUtils {
  GeoUtils._();

  static const double _earthRadiusMeters = 6371000;

  /// Returns great-circle distance in meters between two coordinates.
  static double distanceMeters({
    required double latitudeA,
    required double longitudeA,
    required double latitudeB,
    required double longitudeB,
  }) {
    _validateCoordinate(latitudeA, longitudeA);
    _validateCoordinate(latitudeB, longitudeB);

    final latDelta = _toRadians(latitudeB - latitudeA);
    final lngDelta = _toRadians(longitudeB - longitudeA);
    final latARad = _toRadians(latitudeA);
    final latBRad = _toRadians(latitudeB);

    final haversine = math.pow(math.sin(latDelta / 2), 2) +
        math.cos(latARad) *
            math.cos(latBRad) *
            math.pow(math.sin(lngDelta / 2), 2);
    final centralAngle =
        2 * math.asin(math.sqrt(haversine.clamp(0.0, 1.0).toDouble()));

    return _earthRadiusMeters * centralAngle;
  }

  /// Checks whether [latitude],[longitude] is inside [radiusMeters] of center.
  static bool isWithinGeofence({
    required double latitude,
    required double longitude,
    required double centerLatitude,
    required double centerLongitude,
    required double radiusMeters,
  }) {
    if (!radiusMeters.isFinite || radiusMeters < 0) {
      throw ArgumentError.value(radiusMeters, 'radiusMeters');
    }
    return distanceMeters(
          latitudeA: latitude,
          longitudeA: longitude,
          latitudeB: centerLatitude,
          longitudeB: centerLongitude,
        ) <=
        radiusMeters;
  }

  /// Returns initial bearing in degrees [0, 360) from A to B.
  static double bearingDegrees({
    required double latitudeA,
    required double longitudeA,
    required double latitudeB,
    required double longitudeB,
  }) {
    _validateCoordinate(latitudeA, longitudeA);
    _validateCoordinate(latitudeB, longitudeB);

    final lat1 = _toRadians(latitudeA);
    final lat2 = _toRadians(latitudeB);
    final dLon = _toRadians(longitudeB - longitudeA);

    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }

  /// Converts a bearing in degrees to a 8-point compass label.
  static String compassDirection(double bearingDegrees) {
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final normalized = ((bearingDegrees % 360) + 360) % 360;
    final index = ((normalized + 22.5) / 45).floor() % 8;
    return directions[index];
  }

  /// Formats distance in meters into readable meters or kilometers.
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180;

  static void _validateCoordinate(double latitude, double longitude) {
    if (!latitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        !longitude.isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError(
        'Coordinates must be valid latitude/longitude values.',
      );
    }
  }
}
