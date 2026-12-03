import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/gps_point_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';
import 'driver_backend_repository.dart';

/// Persistent local repository backed by [SharedPreferences] for offline use,
/// development, and testing without requiring live Supabase credentials.
class LocalDriverRepository implements DriverBackendRepository {
  LocalDriverRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _storageKey = 'driver_local_backend_v4';

  @override
  String get backendLabel => 'Local Persistent Backend (Demo / Offline)';

  @override
  bool get isRemote => false;

  @override
  VoidCallback? listenForChanges({
    required String panchayatId,
    required VoidCallback onChange,
  }) =>
      null;

  Map<String, dynamic> _readOrSeed() {
    final raw = _prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    }
    final seeded = _buildSeedState();
    _prefs.setString(_storageKey, jsonEncode(seeded));
    return seeded;
  }

  Future<void> _saveState(Map<String, dynamic> state) async {
    await _prefs.setString(_storageKey, jsonEncode(state));
  }

  Future<void> resetSeedData() async {
    await _saveState(_buildSeedState());
  }

  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final state = _readOrSeed();
    final driver = DriverModel.fromJson(
      Map<String, dynamic>.from(state['driver'] as Map),
    );
    if (email.trim().isNotEmpty &&
        email.trim().toLowerCase() != driver.email.toLowerCase()) {
      throw StateError(
        'Demo mode recognizes driver email ${driver.email} (or leave blank for quick demo sign-in).',
      );
    }
    return driver.id;
  }

  @override
  Future<String?> signInWithPlateAndPin({
    required String vehicleNumber,
    required String pin,
  }) async {
    final state = _readOrSeed();
    final driver = DriverModel.fromJson(
      Map<String, dynamic>.from(state['driver'] as Map),
    );
    final vehicle = VehicleModel.fromJson(
      Map<String, dynamic>.from(state['vehicle'] as Map),
    );
    final expectedPin = state['driver_pin'] as String? ?? '1234';

    final inputPlate = VehicleModel.normalizePlate(vehicleNumber);
    final expectedPlate = VehicleModel.normalizePlate(vehicle.registrationNumber);

    if (inputPlate != expectedPlate) {
      throw StateError(
        'Vehicle plate $vehicleNumber not found (Demo plate: ${vehicle.registrationNumber}).',
      );
    }
    if (pin.trim() != expectedPin) {
      throw StateError('Wrong PIN (Demo PIN: $expectedPin).');
    }
    return driver.id;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<DriverBundle> fetchDriverBundle({String? driverId}) async {
    final state = _readOrSeed();
    final driver = DriverModel.fromJson(
      Map<String, dynamic>.from(state['driver'] as Map),
    );
    final vehicle = state['vehicle'] != null
        ? VehicleModel.fromJson(
            Map<String, dynamic>.from(state['vehicle'] as Map),
          )
        : null;
    final trips = (state['trips'] as List<dynamic>)
        .map((e) => TripModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final disposalMap = <String, DisposalLocationModel>{};
    for (final item in state['disposal_locations'] as List<dynamic>) {
      final loc = DisposalLocationModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
      disposalMap[loc.id] = loc;
    }
    final alerts = (state['alerts'] as List<dynamic>)
        .map((e) => AlertModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return DriverBundle(
      driver: driver,
      vehicle: vehicle,
      trips: trips,
      disposalLocationsById: disposalMap,
      alerts: alerts,
    );
  }

  @override
  Future<void> updateTrip(TripModel trip) async {
    final state = _readOrSeed();
    final trips = (state['trips'] as List<dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final idx = trips.indexWhere((t) => t['id'] == trip.id);
    if (idx >= 0) {
      trips[idx] = trip.toJson();
    } else {
      trips.add(trip.toJson());
    }
    state['trips'] = trips;
    await _saveState(state);
  }

  @override
  Future<void> updateVehicleLocation({
    required String vehicleId,
    required double latitude,
    required double longitude,
    required DateTime updatedAt,
    VehicleStatus? status,
  }) async {
    final state = _readOrSeed();
    if (state['vehicle'] != null) {
      final vehicle = Map<String, dynamic>.from(state['vehicle'] as Map);
      if (vehicle['id'] == vehicleId) {
        vehicle['last_known_lat'] = latitude;
        vehicle['last_known_lng'] = longitude;
        vehicle['last_location_update'] = updatedAt.toIso8601String();
        if (status != null) {
          vehicle['status'] = status.name;
        }
        state['vehicle'] = vehicle;
        await _saveState(state);
      }
    }
  }

  @override
  Future<void> insertGpsLog(GpsPointModel point) async {
    final state = _readOrSeed();
    final logs = List<dynamic>.from(state['gps_logs'] as List<dynamic>? ?? []);
    logs.insert(0, point.toJson());
    if (logs.length > 200) {
      logs.removeRange(200, logs.length);
    }
    state['gps_logs'] = logs;
    await _saveState(state);
  }

  @override
  Future<String> uploadDisposalPhoto({
    required String tripId,
    required String panchayatId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    return 'local://disposal-photos/$panchayatId/$tripId/${DateTime.now().millisecondsSinceEpoch}_$fileName';
  }

  @override
  Future<void> createAlert(AlertModel alert) async {
    final state = _readOrSeed();
    final alerts = List<dynamic>.from(state['alerts'] as List<dynamic>? ?? []);
    alerts.insert(0, alert.toJson());
    state['alerts'] = alerts;
    await _saveState(state);
  }

  static Map<String, dynamic> _buildSeedState() {
    final now = DateTime.now();
    const panchayatId = 'panchayat-chengalpattu-01';

    final driver = DriverModel(
      id: 'drv-01',
      panchayatId: panchayatId,
      name: 'Madan Kumar',
      mobileNumber: '+91 98765 43210',
      email: 'madan.driver@chengalpattu.gov.in',
      licenceNumber: 'TN19-2019004512',
      licenceExpiry: now.add(const Duration(days: 420)),
      assignedVehicleId: 'veh-01',
      assignedVehicleNumber: 'TN-19-SV-1042',
      employmentStatus: DriverEmploymentStatus.active,
    );

    final vehicle = VehicleModel(
      id: 'veh-01',
      panchayatId: panchayatId,
      registrationNumber: 'TN-19-SV-1042',
      vehicleType: 'Vacuum Suction Tanker',
      capacityLitres: 6000,
      ownerId: 'own-01',
      ownerName: 'K. Murugan (Chengalpattu Fleet)',
      ownerPhone: '+91 98400 77889',
      ownerEmail: 'chengalpattu.fleet@gmail.com',
      assignedDriverId: driver.id,
      assignedDriverName: driver.name,
      insuranceExpiry: now.add(const Duration(days: 95)),
      fitnessExpiry: now.add(const Duration(days: 22)),
      status: VehicleStatus.assigned,
      lastKnownLat: 12.6995,
      lastKnownLng: 79.9685,
      lastLocationUpdate: now.subtract(const Duration(minutes: 4)),
    );

    final disposalLocations = [
      const DisposalLocationModel(
        id: 'disp-01',
        panchayatId: panchayatId,
        name: 'Chengalpattu FSTP & STP Plant',
        address: 'G.S.T. Road Treatment Zone, Chengalpattu',
        latitude: 12.6819,
        longitude: 79.9888,
        geofenceRadiusMeters: 200,
        contactPerson: 'S. Arumugam',
        contactNumber: '+91 94431 11220',
        isOperational: true,
        instructions:
            'Enter through Gate 2 and take photo inside the plant area.',
      ),
      const DisposalLocationModel(
        id: 'disp-02',
        panchayatId: panchayatId,
        name: 'Maraimalai Nagar STP Station',
        address: 'Industrial Estate Service Road, Maraimalai Nagar',
        latitude: 12.7745,
        longitude: 80.0180,
        geofenceRadiusMeters: 150,
        contactPerson: 'K. Muthu',
        contactNumber: '+91 94432 88990',
        isOperational: true,
        instructions:
            'Wait for plant operator sign-off before opening discharge valve.',
      ),
    ];

    final trips = [
      TripModel(
        id: 'trip-01',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-101',
        vehicleId: vehicle.id,
        vehicleNumber: vehicle.registrationNumber,
        driverId: driver.id,
        driverName: driver.name,
        collectionLocation: 'Ward 4 Old Bus Stand Septic Tank, Chengalpattu',
        collectionLat: 12.6921,
        collectionLng: 79.9760,
        disposalLocationId: 'disp-01',
        disposalLocationName: 'Chengalpattu FSTP & STP Plant',
        scheduledAt: now.add(const Duration(minutes: 15)),
        status: TripStatus.assigned,
        instructions:
            'Empty septic tank (~5,000 L) and take directly to Chengalpattu plant.',
      ),
      TripModel(
        id: 'trip-02',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-102',
        vehicleId: vehicle.id,
        vehicleNumber: vehicle.registrationNumber,
        driverId: driver.id,
        driverName: driver.name,
        collectionLocation: 'Singaperumal Koil Public Toilet Block',
        collectionLat: 12.7615,
        collectionLng: 80.0028,
        disposalLocationId: 'disp-02',
        disposalLocationName: 'Maraimalai Nagar STP Station',
        scheduledAt: now.add(const Duration(hours: 4)),
        status: TripStatus.assigned,
        instructions:
            'Afternoon shift clearance. Meet ward supervisor at gate.',
      ),
      TripModel(
        id: 'trip-00',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-098',
        vehicleId: vehicle.id,
        vehicleNumber: vehicle.registrationNumber,
        driverId: driver.id,
        driverName: driver.name,
        collectionLocation: 'Chengalpattu Government Hospital Quarter',
        collectionLat: 12.6875,
        collectionLng: 79.9812,
        disposalLocationId: 'disp-01',
        disposalLocationName: 'Chengalpattu FSTP & STP Plant',
        scheduledAt: now.subtract(const Duration(days: 1, hours: 2)),
        startedAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 50)),
        completedAt: now.subtract(const Duration(days: 1, hours: 1)),
        status: TripStatus.completed,
        instructions: 'Completed yesterday morning.',
        progressPercent: 100,
        samplePhotoTitle: 'live_shot_cgl_098.jpg',
        photoTimestamp: now.subtract(const Duration(days: 1, hours: 1, minutes: 5)),
        photoLat: 12.6819,
        photoLng: 79.9888,
        mlVerified: true,
        mlLabels: 'Sewage Tanker Vehicle, Disposal Site',
        mlConfidence: 0.91,
        verificationStatus: DisposalVerificationStatus.approved,
        verificationRemarks: 'Verified inside Chengalpattu FSTP geofence.',
      ),
    ];

    return {
      'driver': driver.toJson(),
      'driver_pin': '1234',
      'vehicle': vehicle.toJson(),
      'disposal_locations': disposalLocations.map((e) => e.toJson()).toList(),
      'trips': trips.map((e) => e.toJson()).toList(),
      'alerts': <Map<String, dynamic>>[],
      'gps_logs': <Map<String, dynamic>>[],
    };
  }
}
