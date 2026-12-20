import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sewage_vehicle_app/app.dart';
import 'package:sewage_vehicle_app/core/config/backend_config.dart';
import 'package:sewage_vehicle_app/core/utils/trip_state_machine.dart';
import 'package:sewage_vehicle_app/models/alert_model.dart';
import 'package:sewage_vehicle_app/models/gps_point_model.dart';
import 'package:sewage_vehicle_app/models/sync_queue_item.dart';
import 'package:sewage_vehicle_app/models/trip_model.dart';
import 'package:sewage_vehicle_app/models/vehicle_model.dart';
import 'package:sewage_vehicle_app/services/driver_backend_repository.dart';
import 'package:sewage_vehicle_app/services/driver_store.dart';
import 'package:sewage_vehicle_app/services/local_driver_repository.dart';
import 'package:sewage_vehicle_app/services/offline_sync_service.dart';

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
  Future<TripModel> createTrip(TripModel trip) => _inner.createTrip(trip);

  @override
  Future<DriverBundle> fetchDriverBundle({String? driverId}) =>
      _inner.fetchDriverBundle(driverId: driverId);

  @override
  Future<void> insertGpsLog(GpsPointModel point) async {
    if (failWrites) throw Exception('Network offline');
    return _inner.insertGpsLog(point);
  }

  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) =>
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

  test('TripStateMachine enforces Developer 2 order and locks End Trip until Paid', () {
    final trip = TripModel(
      id: 't-1',
      panchayatId: 'p-1',
      tripCode: 'TRP-1',
      vehicleId: 'v-1',
      vehicleNumber: 'TN-19-SV-1042',
      driverId: 'd-1',
      driverName: 'Madan Kumar',
      collectionAddress: 'Ward 4',
      customerPhone: '9876543210',
      disposalLocationId: 'disp-01',
      disposalLocationName: 'Chengalpattu FSTP',
      scheduledAt: DateTime.now(),
      status: TripStatus.journeyStarted,
    );

    expect(
      TripStateMachine.validateTransition(trip, TripStatus.atPickup),
      isNull,
    );
    expect(
      TripStateMachine.validateTransition(trip, TripStatus.completed),
      isNotNull,
    );

    final pending = trip.copyWith(
      status: TripStatus.paymentPending,
      paymentStatus: 'Pending',
    );
    expect(
      TripStateMachine.validateTransition(pending, TripStatus.completed),
      contains('locked until payment'),
    );

    final paid = trip.copyWith(
      status: TripStatus.paymentSuccess,
      paymentStatus: 'Paid',
      amount: 1200,
    );
    expect(
      TripStateMachine.validateTransition(paid, TripStatus.completed),
      isNull,
    );
  });

  test('OfflineSyncService deduplicates GPS points and flushes on reconnect', () async {
    final prefs = await SharedPreferences.getInstance();
    final inner = LocalDriverRepository(prefs);
    final flaky = _FlakyWrapperRepository(inner)..failWrites = true;
    final sync = OfflineSyncService(prefs);

    final ts = DateTime(2026, 12, 15, 10, 0, 0);
    final point = GpsPointModel(
      panchayatId: 'p-1',
      tripId: 't-1',
      vehicleId: 'veh-01',
      driverId: 'drv-01',
      latitude: 12.69,
      longitude: 79.97,
      speedMps: 5,
      accuracyMeters: 8,
      heading: 90,
      recordedAt: ts,
    );

    await sync.enqueue(SyncOperationType.gpsLog, point.toJson());
    await sync.enqueue(SyncOperationType.gpsLog, point.toJson());
    expect(sync.pendingCount, 1);

    flaky.failWrites = false;
    final result = await sync.flush(flaky);
    expect(result.flushed, 1);
    expect(result.remaining, 0);
  });

  test('DriverStore enforces single open trip and Developer 2 lifecycle', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalDriverRepository(prefs);
    final store = DriverStore(
      prefs: prefs,
      repository: repo,
      config: const BackendConfig(),
    );

    expect(
      await store.signInWithPlateAndPin(
        vehicleNumber: 'TN-19-SV-1042',
        pin: '1234',
      ),
      isTrue,
    );
    expect(store.hasOpenTrip, isFalse);

    expect(
      await store.createAndStartTrip(
        pickupAddress: 'Ward 4 Main Road',
        customerPhone: '9876543210',
        disposalLocationId: 'disp-01',
      ),
      isTrue,
    );
    expect(store.hasOpenTrip, isTrue);
    expect(store.activeTrip!.status, TripStatus.journeyStarted);

    // Second open trip blocked
    expect(
      await store.createAndStartTrip(
        pickupAddress: 'Another Road',
        customerPhone: '9876543211',
        disposalLocationId: 'disp-01',
      ),
      isFalse,
    );

    expect(await store.advanceTripStatus(TripStatus.atPickup), isTrue);
    expect(await store.advanceTripStatus(TripStatus.loading), isTrue);
    expect(await store.advanceTripStatus(TripStatus.pickupCompleted), isTrue);
    expect(await store.advanceTripStatus(TripStatus.enRouteToFstp), isTrue);
    expect(await store.advanceTripStatus(TripStatus.completed), isFalse);

    store.dispose();
  });

  testWidgets('DriverApp login, New Trip, and History flow', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final store = DriverStore(
      prefs: prefs,
      repository: LocalDriverRepository(prefs),
    );

    await tester.pumpWidget(DriverApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fill'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('New Trip'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Ward 4 Tank');
    await tester.enterText(find.byType(TextField).at(1), '9876543210');
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(find.text('Collected'), findsOneWidget);
    await tester.tap(find.text('Collected'));
    await tester.pumpAndSettle();

    expect(find.text('Finish & Scan'), findsOneWidget);
    await tester.tap(find.text('Finish & Scan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verify QR'));
    await tester.pumpAndSettle();

    expect(find.text('Sample Payment Gateway'), findsOneWidget);
    await tester.tap(find.text('Paid'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('New Trip'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Trip History'), findsOneWidget);

    store.dispose();
  });
}
