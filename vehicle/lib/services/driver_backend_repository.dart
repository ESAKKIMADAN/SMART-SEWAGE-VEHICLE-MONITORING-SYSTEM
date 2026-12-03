import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/gps_point_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';

/// Snapshot of all driver-relevant entities fetched from the backend.
class DriverBundle {
  const DriverBundle({
    required this.driver,
    required this.vehicle,
    required this.trips,
    required this.disposalLocationsById,
    required this.alerts,
  });

  final DriverModel driver;
  final VehicleModel? vehicle;
  final List<TripModel> trips;
  final Map<String, DisposalLocationModel> disposalLocationsById;
  final List<AlertModel> alerts;
}

/// Abstract backend contract implemented by both Supabase and Local storage.
abstract class DriverBackendRepository {
  String get backendLabel;
  bool get isRemote;

  Future<String?> signIn({
    required String email,
    required String password,
  });

  Future<String?> signInWithPlateAndPin({
    required String vehicleNumber,
    required String pin,
  });

  Future<void> signOut();

  Future<DriverBundle> fetchDriverBundle({String? driverId});

  Future<void> updateTrip(TripModel trip);

  Future<void> updateVehicleLocation({
    required String vehicleId,
    required double latitude,
    required double longitude,
    required DateTime updatedAt,
    VehicleStatus? status,
  });

  Future<void> insertGpsLog(GpsPointModel point);

  Future<String> uploadDisposalPhoto({
    required String tripId,
    required String panchayatId,
    required Uint8List bytes,
    required String fileName,
  });

  Future<void> createAlert(AlertModel alert);

  VoidCallback? listenForChanges({
    required String panchayatId,
    required VoidCallback onChange,
  }) =>
      null;
}
