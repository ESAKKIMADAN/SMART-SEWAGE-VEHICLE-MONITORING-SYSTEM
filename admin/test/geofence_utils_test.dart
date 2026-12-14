import 'package:flutter_test/flutter_test.dart';

import 'package:admin/core/utils/geofence_utils.dart';
import 'package:panchayat_admin/core/utils/geofence_utils.dart';

void main() {
  group('GeofenceUtils', () {
    test('same coordinates have zero distance', () {
      expect(
        GeofenceUtils.distanceMeters(
          latitudeA: 12.8,
          longitudeA: 80.02,
          latitudeB: 12.8,
          longitudeB: 80.02,
        ),
        closeTo(0, 0.001),
      );
    });

    test('computes local distances and includes the fence edge', () {
      final distance = GeofenceUtils.distanceMeters(
        latitudeA: 0,
        longitudeA: 0,
        latitudeB: 0.001,
        longitudeB: 0,
      );

      expect(distance, closeTo(111.2, 0.2));
      expect(
        GeofenceUtils.contains(
          latitude: 0.001,
          longitude: 0,
          centerLatitude: 0,
          centerLongitude: 0,
          radiusMeters: 112,
        ),
        isTrue,
      );
      expect(
        GeofenceUtils.contains(
          latitude: 0.001,
          longitude: 0,
          centerLatitude: 0,
          centerLongitude: 0,
          radiusMeters: 100,
        ),
        isFalse,
      );
    });

    test('rejects invalid coordinates and radius', () {
      expect(
        () => GeofenceUtils.distanceMeters(
          latitudeA: 91,
          longitudeA: 0,
          latitudeB: 0,
          longitudeB: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => GeofenceUtils.contains(
          latitude: 0,
          longitude: 0,
          centerLatitude: 0,
          centerLongitude: 0,
          radiusMeters: -1,
        ),
        throwsArgumentError,
      );
    });
  });
}
