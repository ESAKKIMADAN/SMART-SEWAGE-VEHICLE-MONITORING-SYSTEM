import 'dart:math' as math;

class GeofenceUtils {
  GeofenceUtils._();

  static const double _earthRadiusMeters = 6371000;

  static double distanceMeters({
    required double latitudeA,
    required double longitudeA,
    required double latitudeB,
    required double longitudeB,
  }) {
    _validateCoordinate(latitudeA, longitudeA);
    _validateCoordinate(latitudeB, longitudeB);

    final latitudeDelta = _toRadians(latitudeB - latitudeA);
    final longitudeDelta = _toRadians(longitudeB - longitudeA);
    final latitudeARadians = _toRadians(latitudeA);
    final latitudeBRadians = _toRadians(latitudeB);
    final haversine =
        math.pow(math.sin(latitudeDelta / 2), 2) +
        math.cos(latitudeARadians) *
            math.cos(latitudeBRadians) *
            math.pow(math.sin(longitudeDelta / 2), 2);
    final centralAngle =
        2 * math.asin(math.sqrt(haversine.clamp(0.0, 1.0).toDouble()));

    return _earthRadiusMeters * centralAngle;
  }

  static bool contains({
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
