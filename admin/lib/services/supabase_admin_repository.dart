import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/owner_model.dart';
import '../models/payment_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';
import 'admin_backend_repository.dart';

/// Live Supabase PostgreSQL + Realtime + Storage repository for Panchayat Admin.
class SupabaseAdminRepository implements AdminBackendRepository {
  SupabaseAdminRepository(
    this._client, {
    String initialPanchayatId = AppConstants.defaultPanchayatId,
  }) : _panchayatId = initialPanchayatId;

  final SupabaseClient _client;
  String _panchayatId;
  String _adminFullName = '';

  static const String disposalBucket = 'disposal-photos';

  @override
  bool get isRemote => true;

  @override
  String get backendLabel => 'Supabase Live Backend';

  @override
  String get panchayatId => _panchayatId;

  /// Attaches an already-authenticated Supabase session (e.g. from Unified Web Gate).
  void attachSessionProfile({String? panchayatId, String fullName = ''}) {
    if (panchayatId != null && panchayatId.isNotEmpty) {
      _panchayatId = panchayatId;
    }
    _adminFullName = fullName;
  }

  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      var loginEmail = email.trim();
      try {
        final resolved = await _client.rpc(
          'resolve_gate_login_email',
          params: {'p_identifier': loginEmail},
        );
        if (resolved is List && resolved.isNotEmpty) {
          final first = resolved.first as Map<String, dynamic>;
          final resolvedEmail = (first['email'] ?? '') as String;
          if (resolvedEmail.isNotEmpty) loginEmail = resolvedEmail;
        }
      } catch (_) {
        // Fallback cleanly to email login if RPC is not installed yet
      }

      final res = await _client.auth.signInWithPassword(
        email: loginEmail,
        password: password,
      );
      final uid = res.user?.id;
      if (uid == null) return 'Sign-in failed. Please try again.';

      final profile = await _client
          .from('app_profiles')
          .select('role, panchayat_id, full_name')
          .eq('auth_user_id', uid)
          .maybeSingle();

      if (profile == null) {
        await _client.auth.signOut();
        return 'Account has no app_profiles entry. Ask Super Admin to provision Panchayat Admin access.';
      }

      final role = profile['role'] as String?;
      if (role != 'panchayat_admin' && role != 'super_admin') {
        await _client.auth.signOut();
        return 'This login is not authorized for Panchayat Admin.';
      }

      final pid = profile['panchayat_id'] as String?;
      if (pid != null && pid.isNotEmpty) {
        _panchayatId = pid;
      }
      _adminFullName = profile['full_name'] as String? ?? '';
      return null;
    } on AuthException catch (e) {
      return e.message;
    } on PostgrestException catch (e) {
      await _client.auth.signOut();
      return 'Database setup error: ${e.message}';
    } catch (e) {
      return 'Could not connect to server: $e';
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<AdminBundle> loadBundle() async {
    final pRow = await _client
        .from('panchayats')
        .select()
        .eq('id', _panchayatId)
        .maybeSingle();

    final results = await Future.wait([
      _client
          .from('owners')
          .select()
          .eq('panchayat_id', _panchayatId)
          .order('name'),
      _client
          .from('vehicles')
          .select()
          .eq('panchayat_id', _panchayatId)
          .order('registration_number'),
      _client
          .from('drivers')
          .select()
          .eq('panchayat_id', _panchayatId)
          .order('name'),
      _client
          .from('disposal_locations')
          .select()
          .eq('panchayat_id', _panchayatId)
          .order('name'),
      _client
          .from('trips')
          .select()
          .eq('panchayat_id', _panchayatId)
          .order('scheduled_at', ascending: false),
      _client
          .from('alerts')
          .select()
          .eq('panchayat_id', _panchayatId)
          .order('created_at', ascending: false),
    ]);

    List<Map<String, dynamic>> mapList(dynamic raw) =>
        (raw as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

    List<PaymentModel> payments = const [];
    try {
      final rawPayments = await _client
          .from('payments')
          .select()
          .eq('panchayat_id', _panchayatId)
          .order('created_at', ascending: false);
      payments = mapList(rawPayments).map(PaymentModel.fromJson).toList();
    } catch (_) {
      // Payments table is optional until latest SQL migration is applied.
    }

    return AdminBundle(
      panchayatId: _panchayatId,
      panchayatName:
          (pRow?['name'] as String?) ?? AppConstants.defaultPanchayatName,
      panchayatCode:
          (pRow?['code'] as String?) ?? AppConstants.defaultPanchayatCode,
      district: (pRow?['district'] as String?) ?? AppConstants.defaultDistrict,
      adminName: _adminFullName.isNotEmpty
          ? _adminFullName
          : ((pRow?['contact_name'] as String?) ?? AppConstants.defaultAdminName),
      adminEmail: (pRow?['contact_email'] as String?) ??
          _client.auth.currentUser?.email ??
          AppConstants.defaultAdminEmail,
      adminPhone: (pRow?['contact_phone'] as String?) ??
          AppConstants.defaultAdminPhone,
      owners: mapList(results[0]).map(OwnerModel.fromJson).toList(),
      vehicles: mapList(results[1]).map(VehicleModel.fromJson).toList(),
      drivers: mapList(results[2]).map(DriverModel.fromJson).toList(),
      disposalLocations:
          mapList(results[3]).map(DisposalLocationModel.fromJson).toList(),
      trips: mapList(results[4]).map(TripModel.fromJson).toList(),
      payments: payments,
      alerts: mapList(results[5]).map(AlertModel.fromJson).toList(),
    );
  }

  @override
  Future<void> upsertOwner(OwnerModel owner) async {
    await _client.from('owners').upsert(owner.toJson());
  }

  @override
  Future<void> upsertVehicle(VehicleModel vehicle) async {
    final payload = vehicle.toJson();
    try {
      await _client.from('vehicles').upsert(payload);
    } on PostgrestException {
      // Fallback if remote schema has not yet added extended Santhosh vehicle columns.
      final corePayload = Map<String, dynamic>.from(payload)
        ..remove('owner_address')
        ..remove('driver_name')
        ..remove('driver_phone')
        ..remove('parking_location')
        ..remove('login_enabled')
        ..remove('password_reset_required');
      await _client.from('vehicles').upsert(corePayload);
    }
  }

  @override
  Future<void> deleteVehicle(String vehicleId) async {
    await _client.from('vehicles').delete().eq('id', vehicleId);
  }

  @override
  Future<void> upsertDriver(DriverModel driver) async {
    final payload = driver.toJson();
    if (driver.authUserId == null || driver.authUserId!.isEmpty) {
      payload.remove('auth_user_id');
    }
    await _client.from('drivers').upsert(payload);

    final pin = (driver.loginPin ?? '').trim();
    if (pin.length >= 4 && driver.email.trim().isNotEmpty) {
      try {
        await _client.rpc(
          'provision_driver_account',
          params: {
            'p_driver_id': driver.id,
            'p_panchayat_id': driver.panchayatId,
            'p_email': driver.email.trim(),
            'p_pin': pin,
            'p_full_name': driver.name.trim(),
          },
        );
      } catch (_) {
        // Keep driver profile saved even if optional auth provisioning RPC is not installed yet
      }
    }
  }

  @override
  Future<void> upsertDisposalLocation(DisposalLocationModel location) async {
    final payload = location.toJson();
    try {
      await _client.from('disposal_locations').upsert(payload);
    } on PostgrestException {
      // Fallback if remote schema has not yet added extended FSTP login columns.
      final corePayload = Map<String, dynamic>.from(payload)
        ..remove('login_id')
        ..remove('login_enabled')
        ..remove('password_reset_required');
      await _client.from('disposal_locations').upsert(corePayload);
    }
  }

  @override
  Future<void> upsertTrip(TripModel trip) async {
    await _client.from('trips').upsert(trip.toJson());
  }

  @override
  Future<void> updateAlert(AlertModel alert) async {
    await _client.from('alerts').upsert(alert.toJson());
  }

  @override
  Future<void> updatePanchayatInfo({
    required String panchayatId,
    required String name,
    required String code,
    required String district,
    required String contactName,
    required String contactPhone,
    required String contactEmail,
  }) async {
    await _client.from('panchayats').update({
      'name': name,
      'code': code,
      'district': district,
      'contact_name': contactName,
      'contact_phone': contactPhone,
      'contact_email': contactEmail,
    }).eq('id', panchayatId);
  }

  @override
  Future<String?> signedPhotoUrl(String storagePath) async {
    if (storagePath.isEmpty ||
        storagePath.startsWith('live-scanner://') ||
        storagePath.startsWith('offline-pending://')) {
      return null;
    }
    try {
      return await _client.storage
          .from(disposalBucket)
          .createSignedUrl(storagePath, 300);
    } catch (_) {
      return null;
    }
  }

  @override
  void Function() listenForChanges(void Function() onChange) {
    final channel = _client.channel('panchayat-admin-live-$_panchayatId');
    for (final table in const [
      'panchayats',
      'owners',
      'vehicles',
      'drivers',
      'disposal_locations',
      'trips',
      'gps_logs',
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
