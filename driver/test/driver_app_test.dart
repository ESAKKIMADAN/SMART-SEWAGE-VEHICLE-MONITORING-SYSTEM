import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sewage_driver_app/app.dart';
import 'package:sewage_driver_app/core/config/backend_config.dart';
import 'package:sewage_driver_app/core/utils/geo_utils.dart';
import 'package:sewage_driver_app/core/utils/trip_state_machine.dart';
import 'package:sewage_driver_app/models/alert_model.dart';
import 'package:sewage_driver_app/models/gps_point_model.dart';
import 'package:sewage_driver_app/models/sync_queue_item.dart';
import 'package:sewage_driver_app/models/trip_model.dart';
import 'package:sewage_driver_app/models/vehicle_model.dart';
import 'package:sewage_driver_app/services/driver_backend_repository.dart';
import 'package:sewage_driver_app/services/driver_store.dart';
import 'package:sewage_driver_app/services/local_driver_repository.dart';
import 'package:sewage_driver_app/services/offline_sync_service.dart';

class _FlakyWrapperRepository implements DriverBackendRepository {
  _FlakyWrapperRepository(this._inner);

  final LocalDriverRepository _inner;
  bool failWrites = false;

  @override
  String get backendLabel => 'Flaky Test Repo';

  @override
  bool get isRemote => true;

  @override
  Future<void> createAlert(AlertModel alert) async {
    if (failWrites) throw Exception('Network offline');
    return _inner.createAlert(alert);
  }

  @override
  Future<DriverBundle> fetchDriverBundle({String? driverId}) =>
      _inner.fetchDriverBundle(driverId: driverId);

  @override
  Future<void> insertGpsLog(GpsPointModel point) async {
    if (failWrites) throw Exception('Network offline');
    return _inner.insertGpsLog(point);
  }

  @override
  Future<String?> signIn({required String email, required String password}) =>
      _inner.signIn(email: email, password: password);

  @override
  Future<void> signOut() => _inner.signOut();

  @override
  Future<void> updateTrip(TripModel trip) async {
    if (failWrites) throw Exception('Network offline');
    return _inner.updateTrip(trip);
  }

  @override
  Future<void> updateVehicleLocation({
    required String vehicleId,
    required double latitude,
    required double longitude,
    required DateTime updatedAt,
    VehicleStatus? status,
  }) async {
    if (failWrites) throw Exception('Network offline');
    return _inner.updateVehicleLocation(
      vehicleId: vehicleId,
      latitude: latitude,
      longitude: longitude,
      updatedAt: updatedAt,
      status: status,
    );
  }

  @override
  Future<String> uploadDisposalPhoto({
    required String tripId,
    required String panchayatId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (failWrites) throw Exception('Network offline');
    return _inner.uploadDisposalPhoto(
      tripId: tripId,
      panchayatId: panchayatId,
      bytes: bytes,
      fileName: fileName,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('GeoUtils (Chengalpattu)', () {
    test('calculates distance, bearing, and geofence containment', () {
      const plantLat = 12.6819;
      const plantLng = 79.9888;

      final zeroDist = GeoUtils.distanceMeters(
        latitudeA: plantLat,
        longitudeA: plantLng,
        latitudeB: plantLat,
        longitudeB: plantLng,
      );
      expect(zeroDist, lessThan(0.1));

      final inside = GeoUtils.isWithinGeofence(
        latitude: 12.6822,
        longitude: 79.9890,
        centerLatitude: plantLat,
        centerLongitude: plantLng,
        radiusMeters: 200,
      );
      expect(inside, isTrue);

      final outside = GeoUtils.isWithinGeofence(
        latitude: 12.6921,
        longitude: 79.9760,
        centerLatitude: plantLat,
        centerLongitude: plantLng,
        radiusMeters: 200,
      );
      expect(outside, isFalse);

      final bearing = GeoUtils.bearingDegrees(
        latitudeA: 12.6921,
        longitudeA: 79.9760,
        latitudeB: plantLat,
        longitudeB: plantLng,
      );
      expect(GeoUtils.compassDirection(bearing), 'SE');
    });
  });

  group('TripStateMachine', () {
    test('enforces sequential stages and requires photo on completion', () {
      final baseTrip = TripModel(
        id: 't1',
        panchayatId: 'panchayat-chengalpattu-01',
        tripCode: 'TRP-CGL-1',
        vehicleId: 'v1',
        vehicleNumber: 'TN-19-SV-1042',
        driverId: 'd1',
        driverName: 'Madan Kumar',
        collectionLocation: 'Ward 4 Chengalpattu',
        disposalLocationId: 'disp-01',
        disposalLocationName: 'Chengalpattu FSTP & STP Plant',
        scheduledAt: DateTime(2026, 12, 1, 9),
        status: TripStatus.assigned,
        instructions: 'Test',
      );

      expect(
        TripStateMachine.validateTransition(baseTrip, TripStatus.inTransit),
        isNotNull,
      );

      var trip = TripStateMachine.applyTransition(baseTrip, TripStatus.started);
      expect(trip.startedAt, isNotNull);
      expect(trip.progressPercent, 15);

      trip = TripStateMachine.applyTransition(
        trip,
        TripStatus.collectionCompleted,
      );
      trip = TripStateMachine.applyTransition(trip, TripStatus.inTransit);
      trip = TripStateMachine.applyTransition(trip, TripStatus.disposalPending);

      expect(
        TripStateMachine.validateTransition(trip, TripStatus.completed),
        contains('disposal photo'),
      );

      final withPhoto = trip.copyWith(samplePhotoTitle: 'proof.jpg');
      final completed = TripStateMachine.applyTransition(
        withPhoto,
        TripStatus.completed,
      );
      expect(completed.status, TripStatus.completed);
      expect(completed.progressPercent, 100);
      expect(completed.completedAt, isNotNull);
    });
  });

  group('OfflineSyncService', () {
    test('queues failed writes and flushes FIFO when backend recovers', () async {
      final prefs = await SharedPreferences.getInstance();
      final local = LocalDriverRepository(prefs);
      final flaky = _FlakyWrapperRepository(local);
      final sync = OfflineSyncService(prefs);

      await sync.enqueue(
        SyncOperationType.alertCreate,
        AlertModel(
          id: 'alt-sync-1',
          panchayatId: 'panchayat-chengalpattu-01',
          type: AlertType.tripDelay,
          severity: AlertSeverity.warning,
          vehicleNumber: 'TN-19-SV-1042',
          tripCode: 'TRP-CGL-101',
          driverName: 'Madan Kumar',
          message: 'Queued offline',
          createdAt: DateTime.now(),
        ).toJson(),
      );

      expect(sync.pendingCount, 1);

      flaky.failWrites = true;
      final failedFlush = await sync.flush(flaky);
      expect(failedFlush.flushed, 0);
      expect(failedFlush.remaining, 1);

      flaky.failWrites = false;
      final okFlush = await sync.flush(flaky);
      expect(okFlush.flushed, 1);
      expect(okFlush.remaining, 0);

      final bundle = await local.fetchDriverBundle();
      expect(bundle.alerts.any((a) => a.id == 'alt-sync-1'), isTrue);
    });
  });

  group('DriverStore end-to-end Chengalpattu trip & backend workflow', () {
    test('handles sign-in, GPS stoppage detection, geofence photo, and completion', () async {
      final prefs = await SharedPreferences.getInstance();
      final local = LocalDriverRepository(prefs);
      final flaky = _FlakyWrapperRepository(local);
      final store = DriverStore(
        prefs: prefs,
        repository: flaky,
        config: const BackendConfig(stoppageThresholdSeconds: 60),
      );

      final signedIn = await store.signIn(
        email: 'madan.driver@chengalpattu.gov.in',
        password: 'demo',
      );
      expect(signedIn, isTrue);
      expect(store.driver?.name, 'Madan Kumar');
      expect(store.vehicle?.registrationNumber, 'TN-19-SV-1042');
      expect(store.activeTrip?.tripCode, 'TRP-CGL-101');

      expect(
        await store.transitionTrip(store.activeTrip!, TripStatus.started),
        isTrue,
      );
      expect(store.vehicle?.status, VehicleStatus.onTrip);

      await store.transitionTrip(
        store.activeTrip!,
        TripStatus.collectionCompleted,
      );
      await store.transitionTrip(store.activeTrip!, TripStatus.inTransit);

      final t0 = DateTime(2026, 12, 1, 10, 0, 0);
      await store.emitSimulatedPoint(
        latitude: 12.6921,
        longitude: 79.9760,
        speedMps: 0.0,
        timestamp: t0,
      );
      await store.emitSimulatedPoint(
        latitude: 12.6921,
        longitude: 79.9760,
        speedMps: 0.0,
        timestamp: t0.add(const Duration(seconds: 75)),
      );
      expect(store.stoppageWarningActive, isTrue);
      expect(
        store.alerts.any((a) => a.type == AlertType.unexpectedStoppage),
        isTrue,
      );

      final blockedUpload = await store.uploadDisposalPhoto(
        trip: store.activeTrip!,
        imageBytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'outside.jpg',
      );
      expect(blockedUpload, isFalse);

      final disposal = store.activeDisposalLocation!;
      await store.emitSimulatedPoint(
        latitude: disposal.latitude,
        longitude: disposal.longitude,
        speedMps: 2.0,
        timestamp: t0.add(const Duration(minutes: 12)),
      );
      expect(store.activeDisposalGeofence?.isInside, isTrue);

      final uploaded = await store.uploadDisposalPhoto(
        trip: store.activeTrip!,
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'inside_proof.jpg',
      );
      expect(uploaded, isTrue);
      expect(store.activeTrip!.status, TripStatus.disposalPending);
      expect(store.activeTrip!.hasDisposalPhoto, isTrue);
      expect(store.activeTrip!.photoLat, disposal.latitude);

      flaky.failWrites = true;
      final completed = await store.transitionTrip(
        store.activeTrip!,
        TripStatus.completed,
      );
      expect(completed, isTrue);
      expect(store.activeTrip!.status, TripStatus.completed);
      expect(store.vehicle!.status, VehicleStatus.assigned);
      expect(store.pendingSyncCount, greaterThan(0));

      flaky.failWrites = false;
      await store.syncPendingQueue();
      expect(store.pendingSyncCount, 0);
    });
  });

  group('DriverApp bilingual UI & navigation test', () {
    testWidgets('supports Tamil/English toggle and signs into Chengalpattu portal', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final store = DriverStore(
        prefs: prefs,
        repository: LocalDriverRepository(prefs),
      );

      await tester.pumpWidget(DriverApp(store: store));
      expect(find.text('Government of Tamil Nadu'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('EN'), findsOneWidget);

      // Toggle to Tamil on Login screen.
      await tester.tap(find.text('தமிழ்'));
      await tester.pumpAndSettle();
      expect(find.text('தமிழ்நாடு அரசு'), findsOneWidget);
      expect(find.text('ஓட்டுநர் உள்நுழைவு'), findsOneWidget);

      // Sign in while in Tamil mode.
      await tester.tap(find.text('உள்நுழைக'));
      await tester.pumpAndSettle();

      expect(find.text('TN-19-SV-1042'), findsWidgets);
      expect(find.text('என் பயணம்'), findsOneWidget);
      expect(find.text('வழி'), findsOneWidget);
      expect(find.text('ஜி.பி.எஸ்'), findsOneWidget);
      expect(find.text('புகைப்படம்'), findsOneWidget);
      expect(find.text('முடிவு/புகார்'), findsOneWidget);

      // Switch back to English via top-right corner button.
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('My Trip'), findsOneWidget);
      expect(find.text('Route'), findsOneWidget);
    });
  });
}
