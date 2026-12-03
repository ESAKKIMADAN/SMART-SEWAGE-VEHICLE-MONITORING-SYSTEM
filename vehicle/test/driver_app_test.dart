import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sewage_vehicle_app/app.dart';
import 'package:sewage_vehicle_app/core/config/backend_config.dart';
import 'package:sewage_vehicle_app/core/utils/geo_utils.dart';
import 'package:sewage_vehicle_app/core/utils/trip_state_machine.dart';
import 'package:sewage_vehicle_app/models/alert_model.dart';
import 'package:sewage_vehicle_app/models/gps_point_model.dart';
import 'package:sewage_vehicle_app/models/sync_queue_item.dart';
import 'package:sewage_vehicle_app/models/trip_model.dart';
import 'package:sewage_vehicle_app/models/vehicle_model.dart';
import 'package:sewage_vehicle_app/services/driver_backend_repository.dart';
import 'package:sewage_vehicle_app/services/driver_store.dart';
import 'package:sewage_vehicle_app/services/local_driver_repository.dart';
import 'package:sewage_vehicle_app/services/ml_platform_stub.dart';
import 'package:sewage_vehicle_app/services/offline_sync_service.dart';
import 'package:sewage_vehicle_app/services/vehicle_ml_service.dart';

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
  Future<String?> signInWithPlateAndPin({
    required String vehicleNumber,
    required String pin,
  }) =>
      _inner.signInWithPlateAndPin(vehicleNumber: vehicleNumber, pin: pin);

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

  @override
  VoidCallback? listenForChanges({
    required String panchayatId,
    required VoidCallback onChange,
  }) =>
      null;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('VehicleMlService & GeoUtils (Chengalpattu)', () {
    test('extracts TN vehicle number plates and verifies disposal scene', () async {
      expect(
        VehicleMlService.extractPlateFromText('Vehicle TN 19 SV 1042'),
        'TN-19-SV-1042',
      );
      expect(
        VehicleMlService.extractPlateFromText('tn19sv1042'),
        'TN-19-SV-1042',
      );
      expect(
        VehicleMlService.extractPlateFromText('IND\nT N 19\n5V 1O42'),
        'TN-19-SV-1042',
      );

      final mlOk = await VehicleMlService.verifyDisposalPhoto(
        imageBytes: Uint8List.fromList(List.filled(24, 7)),
        expectedVehicleNumber: 'TN-19-SV-1042',
        isInsideDisposalGeofence: true,
        disposalSiteName: 'Chengalpattu FSTP & STP Plant',
      );
      expect(mlOk.vehicleRecognized, isTrue);
      expect(mlOk.plateMatched, isTrue);
      expect(mlOk.livenessPassed, isTrue);
      expect(mlOk.atDisposalLocation, isTrue);
      expect(mlOk.isFullyVerified, isTrue);

      // Wrong number plate must fail verification even if vehicle is a garbage truck.
      final wrongPlate = VehicleMlService.evaluateAnalysis(
        analysis: const RawMlAnalysis(
          recognizedText: 'TN-01-XX-9999',
          labels: ['garbage truck (84%)'],
          topConfidence: 0.84,
          ranRealModel: true,
          livenessPassed: true,
        ),
        expectedVehicleNumber: 'TN-19-SV-1042',
        isInsideDisposalGeofence: true,
        disposalSiteName: 'Chengalpattu FSTP & STP Plant',
      );
      expect(wrongPlate.vehicleRecognized, isTrue);
      expect(wrongPlate.plateMatched, isFalse);
      expect(wrongPlate.isFullyVerified, isFalse);

      // Showing a mobile phone screen or printed paper photo with the exact plate must fail anti-spoofing!
      final phoneSpoof = VehicleMlService.evaluateAnalysis(
        analysis: const RawMlAnalysis(
          recognizedText: 'TN-19-SV-1042',
          labels: ['cellular telephone (72%)', 'garbage truck (31%)'],
          topConfidence: 0.72,
          ranRealModel: true,
          livenessPassed: true,
        ),
        expectedVehicleNumber: 'TN-19-SV-1042',
        isInsideDisposalGeofence: true,
        disposalSiteName: 'Chengalpattu FSTP & STP Plant',
      );
      expect(phoneSpoof.livenessPassed, isFalse);
      expect(phoneSpoof.isFullyVerified, isFalse);

      final staticPaperSpoof = VehicleMlService.evaluateAnalysis(
        analysis: const RawMlAnalysis(
          recognizedText: 'TN-19-SV-1042',
          labels: ['garbage truck (78%)'],
          topConfidence: 0.78,
          ranRealModel: true,
          livenessPassed: false,
          spoofReason: 'Static frozen image detected.',
        ),
        expectedVehicleNumber: 'TN-19-SV-1042',
        isInsideDisposalGeofence: true,
        disposalSiteName: 'Chengalpattu FSTP & STP Plant',
      );
      expect(staticPaperSpoof.livenessPassed, isFalse);
      expect(staticPaperSpoof.isFullyVerified, isFalse);

      // Bike / motorcycle / car / random objects must be rejected by ML rules.
      expect(
        VehicleMlService.isSewageTruckLabels(['moped (68%)', 'motor scooter (21%)']),
        isFalse,
      );
      expect(
        VehicleMlService.isSewageTruckLabels(['mountain bike', 'bicycle', 'wheel']),
        isFalse,
      );
      expect(
        VehicleMlService.isSewageTruckLabels(['sports car', 'convertible']),
        isFalse,
      );
      expect(
        VehicleMlService.isSewageTruckLabels(['Vehicle (88%)', 'Car (76%)']),
        isFalse,
      );
      expect(
        VehicleMlService.isSewageTruckLabels(['coffee mug', 'table']),
        isFalse,
      );

      // Heavy truck / tanker / Android ML Kit commercial vehicle classes must be accepted.
      expect(
        VehicleMlService.isSewageTruckLabels(['garbage truck (74%)', 'truck (18%)']),
        isTrue,
      );
      expect(
        VehicleMlService.isSewageTruckLabels(['trailer truck', 'tank']),
        isTrue,
      );
      expect(
        VehicleMlService.isSewageTruckLabels(['Vehicle (85%)', 'Transport (71%)']),
        isTrue,
      );
    });

    test('calculates distance, bearing, and geofence containment', () {
      const plantLat = 12.6819;
      const plantLng = 79.9888;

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

      var trip = TripStateMachine.applyTransition(baseTrip, TripStatus.started);
      trip = TripStateMachine.applyTransition(
        trip,
        TripStatus.collectionCompleted,
      );
      trip = TripStateMachine.applyTransition(trip, TripStatus.inTransit);
      trip = TripStateMachine.applyTransition(trip, TripStatus.disposalPending);

      expect(
        TripStateMachine.validateTransition(trip, TripStatus.completed),
        contains('live ML scanner'),
      );

      final completed = TripStateMachine.applyTransition(
        trip.copyWith(mlVerified: true),
        TripStatus.completed,
      );
      expect(completed.status, TripStatus.completed);
      expect(completed.progressPercent, 100);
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

      flaky.failWrites = true;
      final failedFlush = await sync.flush(flaky);
      expect(failedFlush.remaining, 1);

      flaky.failWrites = false;
      final okFlush = await sync.flush(flaky);
      expect(okFlush.flushed, 1);
      expect(okFlush.remaining, 0);
    });
  });

  group('DriverStore plate+PIN & guided trip workflow', () {
    test('signs in with plate+PIN, tracks stoppage, verifies ML photo, and finishes', () async {
      final prefs = await SharedPreferences.getInstance();
      final local = LocalDriverRepository(prefs);
      final flaky = _FlakyWrapperRepository(local);
      final store = DriverStore(
        prefs: prefs,
        repository: flaky,
        config: const BackendConfig(stoppageThresholdSeconds: 60),
      );

      // Wrong PIN rejected
      expect(
        await store.signInWithPlateAndPin(
          vehicleNumber: 'TN-19-SV-1042',
          pin: '9999',
        ),
        isFalse,
      );

      // Valid plate + PIN succeeds
      expect(
        await store.signInWithPlateAndPin(
          vehicleNumber: 'tn19sv1042',
          pin: '1234',
        ),
        isTrue,
      );
      expect(store.vehicle?.ownerPhone, '+91 98400 77889');
      expect(store.vehicle?.ownerEmail, 'chengalpattu.fleet@gmail.com');

      // Start scheduled trip -> records start coordinates (Depot 12.6995, 79.9685)
      await store.startWorkTrip(store.scheduledTrips.first);
      expect(store.activeTrip!.status, TripStatus.started);
      expect(store.activeTrip!.startLat, 12.6995);
      expect(store.activeTrip!.startLng, 79.9685);

      // Blocked from marking work done while not at client house
      expect(store.isAtClientLocation, isFalse);
      expect(await store.markCustomerWorkDone(store.activeTrip!), isFalse);

      // Arrive at client house -> work done unlocked
      await store.emitSimulatedPoint(
        latitude: store.activeTrip!.collectionLat!,
        longitude: store.activeTrip!.collectionLng!,
        speedMps: 1.0,
      );
      expect(store.isAtClientLocation, isTrue);
      expect(await store.markCustomerWorkDone(store.activeTrip!), isTrue);
      expect(store.activeTrip!.status, TripStatus.inTransit);

      // Blocked from reaching release place, taking photo, or finishing while outside disposal geofence
      expect(store.isAtDisposalLocation, isFalse);
      expect(await store.markReachedDisposalPlace(store.activeTrip!), isFalse);
      expect(
        await store.uploadDisposalPhoto(
          trip: store.activeTrip!,
          imageBytes: Uint8List.fromList(List.filled(32, 9)),
          fileName: 'outside.jpg',
        ),
        isFalse,
      );

      // Move inside disposal geofence -> reached, live photo ML verified, and finish unlocked
      final disposal = store.activeDisposalLocation!;
      await store.emitSimulatedPoint(
        latitude: disposal.latitude,
        longitude: disposal.longitude,
        speedMps: 2.0,
      );
      expect(store.isAtDisposalLocation, isTrue);
      expect(await store.markReachedDisposalPlace(store.activeTrip!), isTrue);
      expect(store.activeTrip!.status, TripStatus.disposalPending);

      final liveMl = await VehicleMlService.verifyDisposalPhoto(
        imageBytes: Uint8List.fromList(List.filled(32, 9)),
        expectedVehicleNumber: 'TN-19-SV-1042',
        isInsideDisposalGeofence: true,
        disposalSiteName: disposal.name,
      );
      final verified = await store.completeLiveScannerVerification(
        trip: store.activeTrip!,
        mlResult: liveMl,
      );
      expect(verified, isTrue);
      expect(store.activeTrip!.mlVerified, isTrue);
      expect(store.activeTrip!.disposalPhotoUrl, startsWith('live-scanner://'));

      // Finish trip strictly via finishTrip -> moves to completedTrips (Old Logs)
      expect(await store.finishTrip(store.activeTrip!), isTrue);
      expect(store.completedTrips.any((t) => t.tripCode == 'TRP-CGL-101'), isTrue);
    });
  });

  group('DriverApp 4-tab guided UI test', () {
    testWidgets('scans plate, logs in with PIN, shows Works, Map, Old Logs, Account & Tamil toggle', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      final prefs = await SharedPreferences.getInstance();
      final store = DriverStore(
        prefs: prefs,
        repository: LocalDriverRepository(prefs),
      );

      await tester.pumpWidget(DriverApp(store: store));
      expect(find.text('Scan Number Plate'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('EN'), findsOneWidget);

      // Tap Scan Number Plate -> opens live scanner -> Demo fills plate automatically,
      // then driver enters PIN password and taps Login.
      await tester.tap(find.text('Scan Number Plate'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Demo'));
      await tester.pumpAndSettle();
      final plateField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Vehicle Number (Username)'),
      );
      expect(plateField.controller?.text, 'TN-19-SV-1042');

      await tester.enterText(
        find.widgetWithText(TextField, 'Login PIN (Password)'),
        '1234',
      );
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      // 4 clean tabs
      expect(find.text('Works'), findsOneWidget);
      expect(find.text('Map'), findsOneWidget);
      expect(find.text('Old Logs'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);

      // Page 1: Scheduled works has Start button -> tapping Start opens Map
      expect(find.text('Start'), findsWidgets);
      await tester.tap(find.text('Start').first);
      await tester.pumpAndSettle();

      // Page 2: Map shows Dropped / Work Done locked until client house reached
      await tester.ensureVisible(find.text('Dropped / Work Done'));
      expect(find.text('Dropped / Work Done'), findsOneWidget);
      expect(
        find.text('Reach client house coordinates to unlock'),
        findsOneWidget,
      );

      // Page 3: Old Logs shows previous completed trip TRP-CGL-098
      await tester.tap(find.text('Old Logs'));
      await tester.pumpAndSettle();
      expect(find.text('TRP-CGL-098'), findsOneWidget);

      // Page 4: Account shows vehicle, owner phone & gmail, and driver details
      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();
      expect(find.text('K. Murugan (Chengalpattu Fleet)'), findsOneWidget);
      expect(find.text('+91 98400 77889'), findsOneWidget);
      expect(find.text('chengalpattu.fleet@gmail.com'), findsOneWidget);
      expect(find.text('Madan Kumar'), findsOneWidget);

      // Toggle Tamil in top-right corner
      await tester.tap(find.text('தமிழ்'));
      await tester.pumpAndSettle();
      expect(find.text('வாகன விவரம்'), findsOneWidget);
      expect(find.text('உரிமையாளர் விவரம்'), findsOneWidget);
    });
  });
}
