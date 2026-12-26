import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/gps_point_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';
import 'driver_backend_repository.dart';

/// Live Supabase backend repository for the Driver APK.
class SupabaseDriverRepository implements DriverBackendRepository {
  SupabaseDriverRepository(this._client);

  final SupabaseClient _client;

  static const String disposalBucket = 'disposal-photos';

  @override
  String get backendLabel => 'Supabase Live Backend';

  @override
  bool get isRemote => true;

  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw StateError('Authentication succeeded without a user record.');
    }

    final driverRow = await _client
        .from('drivers')
        .select('id')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (driverRow == null) {
      throw StateError(
        'No driver profile linked to auth user ${user.email ?? user.id}.',
      );
    }
    return driverRow['id'] as String;
  }

  @override
  Future<String?> signInWithPlateAndPin({
    required String vehicleNumber,
    required String pin,
  }) async {
    final cleanPlate = VehicleModel.normalizePlate(vehicleNumber);
    final trimmedPin = pin.trim();
    if (cleanPlate.isEmpty || trimmedPin.isEmpty) {
      throw StateError('Enter both vehicle number and PIN.');
    }

    // Resolve driver auth email via security-definer RPC so RLS stays enforced.
    String? driverId;
    String? email;
    try {
      final rpcRes = await _client.rpc(
        'resolve_driver_login_email',
        params: {
          'p_vehicle_number': vehicleNumber,
          'p_pin': trimmedPin,
        },
      );
      if (rpcRes is List && rpcRes.isNotEmpty) {
        final first = Map<String, dynamic>.from(rpcRes.first as Map);
        driverId = first['driver_id'] as String?;
        email = first['email'] as String?;
      }
    } catch (_) {
      // Fall back to direct query only if RPC is unavailable / RLS disabled.
    }

    if (driverId == null || email == null) {
      final vehicleRows = await _client
          .from('vehicles')
          .select('id, registration_number, assigned_driver_id');

      Map<String, dynamic>? matchedVehicle;
      for (final row in vehicleRows as List<dynamic>) {
        final map = Map<String, dynamic>.from(row as Map);
        final reg = map['registration_number'] as String? ?? '';
        if (VehicleModel.normalizePlate(reg) == cleanPlate) {
          matchedVehicle = map;
          break;
        }
      }

      if (matchedVehicle == null ||
          matchedVehicle['assigned_driver_id'] == null) {
        throw StateError('No driver assigned to vehicle $vehicleNumber.');
      }

      final driverRow = await _client
          .from('drivers')
          .select('id, email, login_pin')
          .eq('id', matchedVehicle['assigned_driver_id'] as String)
          .single();

      final storedPin = driverRow['login_pin'] as String?;
      if (storedPin != null &&
          storedPin.isNotEmpty &&
          storedPin != trimmedPin) {
        throw StateError('Invalid PIN for vehicle $vehicleNumber.');
      }

      driverId = driverRow['id'] as String;
      email = driverRow['email'] as String;
    }

    try {
      await _client.auth.signInWithPassword(email: email, password: trimmedPin);
    } catch (_) {
      // Allow direct table-verified login when Supabase Auth user is not provisioned.
    }
    return driverId;
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<DriverBundle> fetchDriverBundle({String? driverId}) async {
    final user = _client.auth.currentUser;
    if (user == null && (driverId == null || driverId.isEmpty)) {
      throw StateError('Driver is not signed in.');
    }

    final driverMap = driverId != null && driverId.isNotEmpty
        ? await _client.from('drivers').select().eq('id', driverId).single()
        : await _client
            .from('drivers')
            .select()
            .eq('auth_user_id', user!.id)
            .single();

    final driver = DriverModel.fromJson(driverMap);

    VehicleModel? vehicle;
    if (driver.assignedVehicleId != null &&
        driver.assignedVehicleId!.isNotEmpty) {
      final vehicleMap = await _client
          .from('vehicles')
          .select()
          .eq('id', driver.assignedVehicleId!)
          .maybeSingle();
      if (vehicleMap != null) {
        vehicle = VehicleModel.fromJson(vehicleMap);
      }
    }
    if (vehicle == null) {
      final byDriver = await _client
          .from('vehicles')
          .select()
          .eq('assigned_driver_id', driver.id)
          .maybeSingle();
      if (byDriver != null) {
        vehicle = VehicleModel.fromJson(byDriver);
      }
    }

    final vehicleId = vehicle?.id ?? driver.assignedVehicleId;
    final tripRows = (vehicleId != null && vehicleId.isNotEmpty)
        ? await _client
            .from('trips')
            .select()
            .or('driver_id.eq.${driver.id},vehicle_id.eq.$vehicleId')
            .order('scheduled_at', ascending: true)
        : await _client
            .from('trips')
            .select()
            .eq('driver_id', driver.id)
            .order('scheduled_at', ascending: true);
    final trips = (tripRows as List<dynamic>)
        .map((row) => TripModel.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();

    final disposalRows = await _client
        .from('disposal_locations')
        .select()
        .eq('panchayat_id', driver.panchayatId);
    final disposalLocations = <String, DisposalLocationModel>{};
    for (final row in disposalRows as List<dynamic>) {
      final loc = DisposalLocationModel.fromJson(
        Map<String, dynamic>.from(row as Map),
      );
      disposalLocations[loc.id] = loc;
    }

    final alertRows = await _client
        .from('alerts')
        .select()
        .eq('panchayat_id', driver.panchayatId)
        .order('created_at', ascending: false)
        .limit(50);
    final alerts = (alertRows as List<dynamic>)
        .map(
          (row) => AlertModel.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList();

    return DriverBundle(
      driver: driver,
      vehicle: vehicle,
      trips: trips,
      disposalLocationsById: disposalLocations,
      alerts: alerts,
    );
  }

  @override
  Future<TripModel> createTrip(TripModel trip) async {
    final payload = trip.toJson();
    try {
      final row = await _client.from('trips').insert(payload).select().single();
      return TripModel.fromJson(Map<String, dynamic>.from(row));
    } catch (_) {
      // Fallback if optional Developer 2 columns (customer_phone, amount, payment_status)
      // are not yet added on the remote table.
      final core = Map<String, dynamic>.from(payload)
        ..remove('customer_phone')
        ..remove('amount')
        ..remove('payment_status');
      final row = await _client.from('trips').insert(core).select().single();
      return TripModel.fromJson(Map<String, dynamic>.from(row));
    }
  }

  @override
  Future<void> updateTrip(TripModel trip) async {
    final payload = trip.toJson();
    try {
      await _client.from('trips').update(payload).eq('id', trip.id);
    } catch (_) {
      final core = Map<String, dynamic>.from(payload)
        ..remove('customer_phone')
        ..remove('amount')
        ..remove('payment_status');
      await _client.from('trips').update(core).eq('id', trip.id);
    }
  }

  @override
  Future<void> updateVehicleLocation({
    required String vehicleId,
    required double latitude,
    required double longitude,
    required DateTime updatedAt,
    VehicleStatus? status,
  }) async {
    final payload = <String, dynamic>{
      'last_known_lat': latitude,
      'last_known_lng': longitude,
      'last_location_update': updatedAt.toIso8601String(),
    };
    if (status != null) {
      payload['status'] = status.name;
    }
    await _client.from('vehicles').update(payload).eq('id', vehicleId);
  }

  @override
  Future<void> insertGpsLog(GpsPointModel point) async {
    await _client.from('gps_logs').insert(point.toJson());
  }

  @override
  Future<void> createAlert(AlertModel alert) async {
    await _client.from('alerts').insert(alert.toJson());
  }

  @override
  VoidCallback? listenForChanges({
    required String panchayatId,
    required VoidCallback onChange,
  }) {
    final channel = _client.channel('driver-live-$panchayatId');
    for (final table in const [
      'trips',
      'vehicles',
      'drivers',
      'disposal_locations',
      'alerts',
    ]) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => onChange(),
      );
    }
    channel.subscribe();
    return () => _client.removeChannel(channel);
  }
}
