import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/backend_config.dart';
import '../core/constants/app_constants.dart';
import '../data/demo_data.dart';
import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/owner_model.dart';
import '../models/payment_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';
import 'admin_backend_repository.dart';
import 'supabase_admin_repository.dart';

/// Persistent/local demonstration implementation of [AdminBackendRepository].
class DemoPanchayatRepository implements AdminBackendRepository {
  DemoPanchayatRepository({
    this.panchayatId = AppConstants.defaultPanchayatId,
    this.panchayatName = AppConstants.defaultPanchayatName,
    this.panchayatCode = AppConstants.defaultPanchayatCode,
    this.district = AppConstants.defaultDistrict,
    this.adminName = AppConstants.defaultAdminName,
    this.adminEmail = AppConstants.defaultAdminEmail,
    this.adminPhone = AppConstants.defaultAdminPhone,
  });

/// Abstract repository contract for future Supabase PostgreSQL / Realtime integration.
/// Every query is scoped by [panchayatId] to align with Row Level Security (RLS).
abstract class PanchayatDataRepository {
  String get panchayatId;
  List<VehicleModel> loadVehicles();
  List<OwnerModel> loadOwners();
  List<DriverModel> loadDrivers();
  List<DisposalLocationModel> loadDisposalLocations();
  List<TripModel> loadTrips();
  List<PaymentModel> loadPayments(List<TripModel> trips);
  List<AlertModel> loadAlerts();
}
  @override
  final String panchayatId;
  final String panchayatName;
  final String panchayatCode;
  final String district;
  final String adminName;
  final String adminEmail;
  final String adminPhone;

  static const String demoLoginId = 'CGL-ADMIN-01';
  static const String demoPassword = 'admin123';

  @override
  bool get isRemote => false;

  @override
  String get backendLabel => 'Demo Mode (Chengalpattu Sample Fleet)';

  @override
  Future<String?> signIn({required String email, required String password}) async {
    final id = email.trim().toLowerCase();
    if (id.isEmpty || password.isEmpty) {
      return 'Enter Panchayat Admin Login ID (or Email) and Password.';
    }
    final validId = id == demoLoginId.toLowerCase() ||
        id == AppConstants.defaultAdminEmail.toLowerCase() ||
        id == adminEmail.toLowerCase();
    if (!validId || password != demoPassword) {
      return 'Invalid Panchayat Admin ID or password.';
    }
    return null;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AdminBundle> loadBundle() async {
    return AdminBundle(
      panchayatId: panchayatId,
      panchayatName: panchayatName,
      panchayatCode: panchayatCode,
      district: district,
      adminName: adminName,
      adminEmail: adminEmail,
      adminPhone: adminPhone,
      owners: DemoData.buildOwners(panchayatId),
      vehicles: DemoData.buildVehicles(panchayatId),
      drivers: DemoData.buildDrivers(panchayatId),
      disposalLocations: DemoData.buildDisposalLocations(panchayatId),
      trips: DemoData.buildTrips(panchayatId),
      payments: DemoData.buildPayments(
        panchayatId,
        DemoData.buildTrips(panchayatId),
      ),
      alerts: DemoData.buildAlerts(panchayatId),
    );
  }

  @override
  Future<void> upsertOwner(OwnerModel owner) async {}

  @override
  List<PaymentModel> loadPayments(List<TripModel> trips) =>
      DemoData.buildPayments(panchayatId, trips);

  @override
  List<AlertModel> loadAlerts() => DemoData.buildAlerts(panchayatId);
  Future<void> upsertVehicle(VehicleModel vehicle) async {}

  @override
  Future<void> deleteVehicle(String vehicleId) async {}

  @override
  Future<void> upsertDriver(DriverModel driver) async {}

  @override
  Future<void> upsertDisposalLocation(DisposalLocationModel location) async {}

  @override
  Future<void> upsertTrip(TripModel trip) async {}

  @override
  Future<void> updateAlert(AlertModel alert) async {}

  @override
  Future<void> updatePanchayatInfo({
    required String panchayatId,
    required String name,
    required String code,
    required String district,
    required String contactName,
    required String contactPhone,
    required String contactEmail,
  }) async {}

  @override
  Future<String?> signedPhotoUrl(String storagePath) async => null;

  @override
  void Function() listenForChanges(void Function() onChange) => () {};
}

/// Central reactive state store for Panchayat Admin (supports Demo & Live Supabase).
class PanchayatAdminStore extends ChangeNotifier {
  PanchayatAdminStore({PanchayatDataRepository? repository})
      : _repository = repository ?? DemoPanchayatRepository() {
    _vehicles = _repository.loadVehicles();
    _owners = _repository.loadOwners();
    _drivers = _repository.loadDrivers();
    _disposalLocations = _repository.loadDisposalLocations();
    _trips = _repository.loadTrips();
    _payments = _repository.loadPayments(_trips);
    _alerts = _repository.loadAlerts();
  PanchayatAdminStore({
    AdminBackendRepository? repository,
    SharedPreferences? prefs,
    AdminBackendConfig config = const AdminBackendConfig(),
  })  : _repository = repository ?? DemoPanchayatRepository(),
        _prefs = prefs,
        _config = config {
    _seedInitialSyncState();
  }

  static const String _prefSupabaseUrl = 'admin_supabase_url';
  static const String _prefSupabaseAnonKey = 'admin_supabase_anon_key';

  final SharedPreferences? _prefs;
  AdminBackendRepository _repository;
  AdminBackendConfig _config;

  bool _isSignedIn = false;
  bool _isBusy = false;
  String? _errorMessage;
  DateTime? _lastUpdated;

  Timer? _refreshTimer;
  Timer? _debounce;
  void Function()? _stopListening;
  bool _disposed = false;

  late List<VehicleModel> _vehicles;
  late List<OwnerModel> _owners;
  late List<DriverModel> _drivers;
  late List<DisposalLocationModel> _disposalLocations;
  late List<TripModel> _trips;
  late List<PaymentModel> _payments;
  late List<AlertModel> _alerts;

  String _panchayatName = AppConstants.defaultPanchayatName;
  String _panchayatCode = AppConstants.defaultPanchayatCode;
  String _district = AppConstants.defaultDistrict;
  String _adminName = AppConstants.defaultAdminName;
  String _adminEmail = AppConstants.defaultAdminEmail;
  String _adminPhone = AppConstants.defaultAdminPhone;
  bool _notifyCriticalAlerts = true;
  bool _notifyDisposalPending = true;
  bool _notifyMaintenanceReminders = true;
  bool _notifyDailyDigest = false;

  void _seedInitialSyncState() {
    final pid = _repository.panchayatId;
    if (_repository.isRemote) {
      _vehicles = <VehicleModel>[];
      _owners = <OwnerModel>[];
      _drivers = <DriverModel>[];
      _disposalLocations = <DisposalLocationModel>[];
      _trips = <TripModel>[];
      _payments = <PaymentModel>[];
      _alerts = <AlertModel>[];
    } else {
      _owners = DemoData.buildOwners(pid);
      _vehicles = DemoData.buildVehicles(pid);
      _drivers = DemoData.buildDrivers(pid);
      _disposalLocations = DemoData.buildDisposalLocations(pid);
      _trips = DemoData.buildTrips(pid);
      _payments = DemoData.buildPayments(pid, _trips);
      _alerts = DemoData.buildAlerts(pid);
    }
  }

  AdminBackendRepository get repository => _repository;
  AdminBackendConfig get config => _config;
  bool get isRemote => _repository.isRemote;
  bool get isSignedIn => _isSignedIn;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  DateTime? get lastUpdated => _lastUpdated;

  String get panchayatId => _repository.panchayatId;
  String get panchayatName => _panchayatName;
  String get panchayatCode => _panchayatCode;
  String get district => _district;
  String get adminName => _adminName;
  String get adminEmail => _adminEmail;
  String get adminPhone => _adminPhone;
  bool get notifyCriticalAlerts => _notifyCriticalAlerts;
  bool get notifyDisposalPending => _notifyDisposalPending;
  bool get notifyMaintenanceReminders => _notifyMaintenanceReminders;
  bool get notifyDailyDigest => _notifyDailyDigest;

  List<VehicleModel> get vehicles => List.unmodifiable(_vehicles);
  List<OwnerModel> get owners => List.unmodifiable(_owners);
  List<DriverModel> get drivers => List.unmodifiable(_drivers);
  List<DisposalLocationModel> get disposalLocations =>
      List.unmodifiable(_disposalLocations);
  List<TripModel> get trips => List.unmodifiable(_trips);
  List<PaymentModel> get payments => List.unmodifiable(_payments);
  List<AlertModel> get alerts => List.unmodifiable(_alerts);

  // Dashboard KPI getters
  int get totalVehiclesCount => _vehicles.length;
  int get activeVehiclesCount => _vehicles
      .where((v) =>
          v.status == VehicleStatus.onTrip ||
          v.status == VehicleStatus.assigned)
      .length;
  int get availableVehiclesCount =>
      _vehicles.where((v) => v.status == VehicleStatus.available).length;
  int get totalDriversCount => _drivers.length;
  int get ongoingTripsCount => _trips.where((t) => t.status.isOngoing).length;
  int get completedTripsCount =>
      _trips.where((t) => t.status == TripStatus.completed).length;
  int get completedTripsTodayCount => _trips.where((trip) {
        final completedAt = trip.completedAt;
        return trip.status == TripStatus.completed &&
            completedAt != null &&
            _isToday(completedAt);
      }).length;
  int get completedTripsTodayCount => _trips
      .where((trip) =>
          trip.status == TripStatus.completed &&
          _isToday(trip.completedAt ?? trip.scheduledAt))
      .length;
  int get paymentsTodayCount =>
      _payments.where((payment) => _isToday(payment.createdAt)).length;
  double get paymentsTodayTotal => _payments
      .where((payment) =>
          payment.status == PaymentStatus.paid && _isToday(payment.createdAt))
      .fold(0, (total, payment) => total + payment.amount);
      .fold<double>(0, (total, payment) => total + payment.amount);
  int get pendingVerificationCount => _trips
      .where((t) =>
          t.hasDisposalPhoto &&
          t.verificationStatus == DisposalVerificationStatus.pending)
      .length;
  int get activeAlertsCount => _alerts.where((a) => !a.isResolved).length;

  static AdminBackendConfig loadSavedBackendConfig(SharedPreferences prefs) {
    final url = prefs.getString(_prefSupabaseUrl);
    final anonKey = prefs.getString(_prefSupabaseAnonKey);
    return AdminBackendConfig(
      supabaseUrl: (url != null && url.isNotEmpty)
          ? url
          : AdminBackendConfig.defaultSupabaseUrl,
      supabaseAnonKey: (anonKey != null && anonKey.isNotEmpty)
          ? anonKey
          : AdminBackendConfig.defaultSupabaseAnonKey,
    );
  }

  Future<bool> configureBackend({
    required String supabaseUrl,
    required String supabaseAnonKey,
    required bool useSupabase,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _prefs?.setString(_prefSupabaseUrl, supabaseUrl.trim());
      await _prefs?.setString(_prefSupabaseAnonKey, supabaseAnonKey.trim());
      _config = _config.copyWith(
        supabaseUrl: supabaseUrl.trim(),
        supabaseAnonKey: supabaseAnonKey.trim(),
      );

      if (useSupabase && _config.hasSupabaseCredentials) {
        try {
          await Supabase.initialize(
            url: _config.supabaseUrl,
            publishableKey: _config.supabaseAnonKey,
          );
        } catch (_) {
          // Already initialized in this isolate
        }
        _repository = SupabaseAdminRepository(Supabase.instance.client);
      } else {
        _repository = DemoPanchayatRepository();
        _seedInitialSyncState();
      }
      _isSignedIn = false;
      stopRealtime();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to configure Supabase: $e';
      return false;
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final err = await _repository.signIn(email: email, password: password);
      if (err != null) {
        _errorMessage = err;
        return false;
      }
      await refreshData(silent: true);
      _isSignedIn = true;
      _startRealtime();
      return true;
    } catch (e) {
      _errorMessage = '$e';
      return false;
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Attaches a Super-Admin-provisioned Demo Panchayat session from Web Gate.
  Future<bool> attachDemoPanchayat({
    required String panchayatId,
    required String panchayatName,
    String district = AppConstants.defaultDistrict,
    String adminName = AppConstants.defaultAdminName,
    String adminEmail = AppConstants.defaultAdminEmail,
    String adminPhone = AppConstants.defaultAdminPhone,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _repository = DemoPanchayatRepository(
        panchayatId: panchayatId,
        panchayatName: panchayatName,
        panchayatCode: panchayatId.toUpperCase(),
        district: district,
        adminName: adminName,
        adminEmail: adminEmail,
        adminPhone: adminPhone,
      );
      await refreshData(silent: true);
      _isSignedIn = true;
      return true;
    } catch (e) {
      _errorMessage = '$e';
      return false;
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Attaches an active Supabase Auth session verified by an outer Web Gate.
  Future<bool> attachSupabaseSession({
    String? panchayatId,
    String fullName = '',
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final repo = SupabaseAdminRepository(
        Supabase.instance.client,
        initialPanchayatId: (panchayatId != null && panchayatId.isNotEmpty)
            ? panchayatId
            : AppConstants.defaultPanchayatId,
      )..attachSessionProfile(panchayatId: panchayatId, fullName: fullName);
      _repository = repo;
      await refreshData(silent: true);
      _isSignedIn = true;
      _startRealtime();
      return true;
    } catch (e) {
      _errorMessage = '$e';
      return false;
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> signOut() async {
    stopRealtime();
    await _repository.signOut();
    _isSignedIn = false;
    _errorMessage = null;
    if (!_disposed) notifyListeners();
  }

  void _startRealtime() {
    stopRealtime();
    if (!_repository.isRemote) return;
    _refreshTimer = Timer.periodic(
      Duration(seconds: _config.refreshSeconds),
      (_) => refreshData(silent: true),
    );
    _stopListening = _repository.listenForChanges(() {
      _debounce ??= Timer(const Duration(seconds: 2), () {
        _debounce = null;
        refreshData(silent: true);
      });
    });
  }

  void stopRealtime() {
    _refreshTimer?.cancel();
    _debounce?.cancel();
    _debounce = null;
    _stopListening?.call();
    _refreshTimer = null;
    _stopListening = null;
  }

  Future<void> refreshData({bool silent = false}) async {
    if (!silent) {
      _isBusy = true;
      _errorMessage = null;
      notifyListeners();
    }
    try {
      final bundle = await _repository.loadBundle();
      _panchayatName = bundle.panchayatName;
      _panchayatCode = bundle.panchayatCode;
      _district = bundle.district;
      _adminName = bundle.adminName;
      _adminEmail = bundle.adminEmail;
      _adminPhone = bundle.adminPhone;
      _owners = List.of(bundle.owners);
      _vehicles = List.of(bundle.vehicles);
      _drivers = List.of(bundle.drivers);
      _disposalLocations = List.of(bundle.disposalLocations);
      _trips = List.of(bundle.trips);
      _payments = List.of(bundle.payments);
      _alerts = List.of(bundle.alerts);
      _lastUpdated = DateTime.now();
      _errorMessage = null;
    } catch (e) {
      if (!silent || _lastUpdated == null) {
        _errorMessage = 'Failed to sync from backend: $e';
      }
    } finally {
      if (!silent) _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<String?> signedPhotoUrl(String storagePath) =>
      _repository.signedPhotoUrl(storagePath);

  void _runWrite(Future<void> Function() op) {
    unawaited(
      op().catchError((Object e) {
        _errorMessage = 'Sync warning: $e';
        if (!_disposed) notifyListeners();
      }),
    );
  }

  bool vehicleNumberExists(String registrationNumber, {String? exceptId}) {
    final normalized = registrationNumber.trim().toUpperCase();
    return _vehicles.any(
      (vehicle) =>
          vehicle.id != exceptId &&
          vehicle.registrationNumber.trim().toUpperCase() == normalized,
    );
  }

  void setVehicleLoginEnabled(String vehicleId, bool enabled) {
    final index = _vehicles.indexWhere((vehicle) => vehicle.id == vehicleId);
    if (index == -1) return;
    final updated = _vehicles[index].copyWith(loginEnabled: enabled);
    _vehicles[index] = updated;
    notifyListeners();
    _runWrite(() => _repository.upsertVehicle(updated));
  }

  void requestVehiclePasswordReset(String vehicleId) {
    final index = _vehicles.indexWhere((vehicle) => vehicle.id == vehicleId);
    if (index == -1) return;
    final updated = _vehicles[index].copyWith(passwordResetRequired: true);
    _vehicles[index] = updated;
    notifyListeners();
    _runWrite(() => _repository.upsertVehicle(updated));
  }

  // Vehicle CRUD
  void addVehicle(VehicleModel vehicle) {
    final enriched = _attachOwnerContact(vehicle);
    _vehicles.insert(0, enriched);
    _syncVehicleDriverLink(enriched);
    notifyListeners();
    _runWrite(() => _repository.upsertVehicle(enriched));
  }

  void updateVehicle(VehicleModel updated) {
    final enriched = _attachOwnerContact(updated);
    final index = _vehicles.indexWhere((v) => v.id == enriched.id);
    if (index != -1) {
      _vehicles[index] = enriched;
      _syncVehicleDriverLink(enriched);
      notifyListeners();
      _runWrite(() => _repository.upsertVehicle(enriched));
    }
  }

  void _syncVehicleDriverLink(VehicleModel vehicle) {
    for (var i = 0; i < _drivers.length; i++) {
      if (_drivers[i].assignedVehicleId == vehicle.id &&
          _drivers[i].id != vehicle.assignedDriverId) {
        final cleared = _drivers[i].copyWith(clearAssignedVehicle: true);
        _drivers[i] = cleared;
        _runWrite(() => _repository.upsertDriver(cleared));
      }
    }
    if (vehicle.assignedDriverId != null) {
      final dIdx = _drivers.indexWhere((d) => d.id == vehicle.assignedDriverId);
      if (dIdx != -1) {
        final linked = _drivers[dIdx].copyWith(
          assignedVehicleId: vehicle.id,
          assignedVehicleNumber: vehicle.registrationNumber,
        );
        _drivers[dIdx] = linked;
        _runWrite(() => _repository.upsertDriver(linked));
      }
    }
  }

  bool vehicleNumberExists(String registrationNumber, {String? exceptId}) =>
      _vehicles.any((vehicle) =>
          vehicle.id != exceptId &&
          vehicle.registrationNumber.toUpperCase() ==
              registrationNumber.toUpperCase());

  void setVehicleLoginEnabled(String vehicleId, bool enabled) {
    final index = _vehicles.indexWhere((vehicle) => vehicle.id == vehicleId);
    if (index == -1) return;
    _vehicles[index] = _vehicles[index].copyWith(loginEnabled: enabled);
    notifyListeners();
  }

  void requestVehiclePasswordReset(String vehicleId) {
    final index = _vehicles.indexWhere((vehicle) => vehicle.id == vehicleId);
    if (index == -1) return;
    _vehicles[index] =
        _vehicles[index].copyWith(passwordResetRequired: true);
    notifyListeners();
  VehicleModel _attachOwnerContact(VehicleModel v) {
    for (final o in _owners) {
      if (o.id == v.ownerId) {
        return v.copyWith(
          ownerName: o.name,
          ownerPhone: o.mobileNumber,
          ownerEmail: o.email,
        );
      }
    }
    return v;
  }

  void deleteVehicle(String vehicleId) {
    _vehicles.removeWhere((v) => v.id == vehicleId);
    for (var i = 0; i < _drivers.length; i++) {
      if (_drivers[i].assignedVehicleId == vehicleId) {
        final cleared = _drivers[i].copyWith(clearAssignedVehicle: true);
        _drivers[i] = cleared;
        _runWrite(() => _repository.upsertDriver(cleared));
      }
    }
    notifyListeners();
    _runWrite(() => _repository.deleteVehicle(vehicleId));
  }

  List<VehicleModel> vehiclesForOwner(String ownerId) =>
      _vehicles.where((v) => v.ownerId == ownerId).toList();

  List<TripModel> tripsForVehicle(String vehicleId) {
    final matchingReg = _vehicles
        .where((v) => v.id == vehicleId)
        .map((v) => v.registrationNumber.trim().toUpperCase())
        .firstOrNull;
    return _trips
        .where(
          (t) =>
              t.vehicleId == vehicleId ||
              (matchingReg != null &&
                  matchingReg.isNotEmpty &&
                  t.vehicleNumber.trim().toUpperCase() == matchingReg),
        )
        .toList();
  }

  void clearError() {
    _errorMessage = null;
    if (!_disposed) notifyListeners();
  }

  List<TripModel> tripsForDriver(String driverId) =>
      _trips.where((t) => t.driverId == driverId).toList();

  List<TripModel> tripsForDisposalLocation(String locationId) =>
      _trips.where((t) => t.disposalLocationId == locationId).toList();

  // Owner CRUD
  void addOwner(OwnerModel owner) {
    _owners.insert(0, owner);
    notifyListeners();
    _runWrite(() => _repository.upsertOwner(owner));
  }

  void updateOwner(OwnerModel updated) {
    final index = _owners.indexWhere((o) => o.id == updated.id);
    if (index != -1) {
      _owners[index] = updated;
      for (var i = 0; i < _vehicles.length; i++) {
        if (_vehicles[i].ownerId == updated.id) {
          _vehicles[i] = _vehicles[i].copyWith(
            ownerName: updated.name,
            ownerPhone: updated.mobileNumber,
            ownerEmail: updated.email,
            ownerAddress: updated.address,
          );
          final v = _vehicles[i].copyWith(
            ownerName: updated.name,
            ownerPhone: updated.mobileNumber,
            ownerEmail: updated.email,
          );
          _vehicles[i] = v;
          _runWrite(() => _repository.upsertVehicle(v));
        }
      }
      notifyListeners();
      _runWrite(() => _repository.upsertOwner(updated));
    }
  }

  // Driver CRUD & Vehicle Assignment
  void addDriver(DriverModel driver) {
    _drivers.insert(0, driver);
    _syncDriverVehicleLink(driver);
    notifyListeners();
    _runWrite(() => _repository.upsertDriver(driver));
  }

  void updateDriver(DriverModel updated) {
    final index = _drivers.indexWhere((d) => d.id == updated.id);
    if (index != -1) {
      _drivers[index] = updated;
      _syncDriverVehicleLink(updated);
      notifyListeners();
      _runWrite(() => _repository.upsertDriver(updated));
    }
  }

  void assignVehicleToDriver({
    required String driverId,
    required String? vehicleId,
  }) {
    final dIdx = _drivers.indexWhere((d) => d.id == driverId);
    if (dIdx == -1) return;

    for (var i = 0; i < _vehicles.length; i++) {
      if (_vehicles[i].assignedDriverId == driverId) {
        final clearedVeh = _vehicles[i].copyWith(clearAssignedDriver: true);
        _vehicles[i] = clearedVeh;
        _runWrite(() => _repository.upsertVehicle(clearedVeh));
      }
    }

    if (vehicleId == null) {
      final clearedDrv = _drivers[dIdx].copyWith(clearAssignedVehicle: true);
      _drivers[dIdx] = clearedDrv;
      _runWrite(() => _repository.upsertDriver(clearedDrv));
    } else {
      final vIdx = _vehicles.indexWhere((v) => v.id == vehicleId);
      if (vIdx != -1) {
        for (var i = 0; i < _drivers.length; i++) {
          if (_drivers[i].id != driverId &&
              _drivers[i].assignedVehicleId == vehicleId) {
            final clearedOther =
                _drivers[i].copyWith(clearAssignedVehicle: true);
            _drivers[i] = clearedOther;
            _runWrite(() => _repository.upsertDriver(clearedOther));
          }
        }
        final vehicle = _vehicles[vIdx];
        final driver = _drivers[dIdx];
        final updatedDrv = driver.copyWith(
          assignedVehicleId: vehicle.id,
          assignedVehicleNumber: vehicle.registrationNumber,
        );
        final updatedVeh = vehicle.copyWith(
          assignedDriverId: driver.id,
          assignedDriverName: driver.name,
        );
        _drivers[dIdx] = updatedDrv;
        _vehicles[vIdx] = updatedVeh;
        _runWrite(() => _repository.upsertDriver(updatedDrv));
        _runWrite(() => _repository.upsertVehicle(updatedVeh));
      }
    }
    notifyListeners();
  }

  void _syncDriverVehicleLink(DriverModel driver) {
    if (driver.assignedVehicleId == null) return;
    for (var i = 0; i < _vehicles.length; i++) {
      if (_vehicles[i].assignedDriverId == driver.id &&
          _vehicles[i].id != driver.assignedVehicleId) {
        final clearedOldVeh =
            _vehicles[i].copyWith(clearAssignedDriver: true);
        _vehicles[i] = clearedOldVeh;
        _runWrite(() => _repository.upsertVehicle(clearedOldVeh));
      }
    }
    for (var i = 0; i < _drivers.length; i++) {
      if (_drivers[i].id != driver.id &&
          _drivers[i].assignedVehicleId == driver.assignedVehicleId) {
        final clearedOtherDrv =
            _drivers[i].copyWith(clearAssignedVehicle: true);
        _drivers[i] = clearedOtherDrv;
        _runWrite(() => _repository.upsertDriver(clearedOtherDrv));
      }
    }
    final vIdx =
        _vehicles.indexWhere((v) => v.id == driver.assignedVehicleId);
    if (vIdx != -1) {
      final linked = _vehicles[vIdx].copyWith(
        assignedDriverId: driver.id,
        assignedDriverName: driver.name,
        driverName: driver.name,
        driverPhone: driver.mobileNumber,
      );
      _vehicles[vIdx] = linked;
      _runWrite(() => _repository.upsertVehicle(linked));
    }
  }

  // Disposal Locations CRUD
  void addDisposalLocation(DisposalLocationModel location) {
    _disposalLocations.insert(0, location);
    notifyListeners();
    _runWrite(() => _repository.upsertDisposalLocation(location));
  }

  void updateDisposalLocation(DisposalLocationModel updated) {
    final index = _disposalLocations.indexWhere((l) => l.id == updated.id);
    if (index != -1) {
      _disposalLocations[index] = updated;
      notifyListeners();
      _runWrite(() => _repository.upsertDisposalLocation(updated));
    }
  }

  void toggleDisposalLocationStatus(String locationId) {
    final index = _disposalLocations.indexWhere((l) => l.id == locationId);
    if (index != -1) {
      final updated = _disposalLocations[index].copyWith(
        isOperational: !_disposalLocations[index].isOperational,
      );
      _disposalLocations[index] = updated;
      notifyListeners();
      _runWrite(() => _repository.upsertDisposalLocation(updated));
    }
  }

  void setDisposalLoginEnabled(String locationId, bool enabled) {
    final index =
        _disposalLocations.indexWhere((location) => location.id == locationId);
    if (index == -1) return;
    _disposalLocations[index] =
        _disposalLocations[index].copyWith(loginEnabled: enabled);
    notifyListeners();
    final updated =
        _disposalLocations[index].copyWith(loginEnabled: enabled);
    _disposalLocations[index] = updated;
    notifyListeners();
    _runWrite(() => _repository.upsertDisposalLocation(updated));
  }

  void requestDisposalPasswordReset(String locationId) {
    final index =
        _disposalLocations.indexWhere((location) => location.id == locationId);
    if (index == -1) return;
    _disposalLocations[index] =
        _disposalLocations[index].copyWith(passwordResetRequired: true);
    notifyListeners();
    final updated =
        _disposalLocations[index].copyWith(passwordResetRequired: true);
    _disposalLocations[index] = updated;
    notifyListeners();
    _runWrite(() => _repository.upsertDisposalLocation(updated));
  }

  // Trip Assignment & Lifecycle
  String? validateTripAssignment({
    required String vehicleId,
    required String driverId,
    required String disposalLocationId,
  }) {
    final vehicle = _vehicles.firstWhere((v) => v.id == vehicleId);
    if (!vehicle.isAvailableForTrip) {
      return 'Vehicle ${vehicle.registrationNumber} is currently "${vehicle.status.label}" and cannot be assigned.';
    }
    final driver = _drivers.firstWhere((d) => d.id == driverId);
    if (!driver.isActiveForAssignment) {
      return 'Driver ${driver.name} is "${driver.employmentStatus.label}" and cannot be assigned.';
    }
    final disposal =
        _disposalLocations.firstWhere((l) => l.id == disposalLocationId);
    if (!disposal.isOperational) {
      return 'Disposal point "${disposal.name}" is currently inactive.';
    }
    return null;
  }

  Future<String?> createTripAssignmentAsync(TripModel trip) async {
    _trips.insert(0, trip);
    notifyListeners();
    try {
      await _repository.upsertTrip(trip);
      final vIdx = _vehicles.indexWhere((v) => v.id == trip.vehicleId);
      if (vIdx != -1 && _vehicles[vIdx].status == VehicleStatus.available) {
        final updatedVeh =
            _vehicles[vIdx].copyWith(status: VehicleStatus.assigned);
        _vehicles[vIdx] = updatedVeh;
        await _repository.upsertVehicle(updatedVeh);
      }
      _errorMessage = null;
      if (!_disposed) notifyListeners();
      return null;
    } catch (e) {
      _trips.removeWhere((t) => t.id == trip.id);
      _errorMessage = 'Could not assign trip: $e';
      if (!_disposed) notifyListeners();
      return _errorMessage;
    }
  }

  Future<String?> updateTripAssignmentAsync(TripModel updated) async {
    final index = _trips.indexWhere((t) => t.id == updated.id);
    final previous = index != -1 ? _trips[index] : null;
    if (index != -1) {
      _trips[index] = updated;
      notifyListeners();
    }
    try {
      await _repository.upsertTrip(updated);
      _errorMessage = null;
      return null;
    } catch (e) {
      if (index != -1 && previous != null) {
        _trips[index] = previous;
      }
      _errorMessage = 'Could not update trip: $e';
      if (!_disposed) notifyListeners();
      return _errorMessage;
    }
  }

  void createTripAssignment(TripModel trip) {
    _trips.insert(0, trip);
    _runWrite(() => _repository.upsertTrip(trip));
    final vIdx = _vehicles.indexWhere((v) => v.id == trip.vehicleId);
    if (vIdx != -1 && _vehicles[vIdx].status == VehicleStatus.available) {
      final updatedVeh = _vehicles[vIdx].copyWith(status: VehicleStatus.assigned);
      _vehicles[vIdx] = updatedVeh;
      _runWrite(() => _repository.upsertVehicle(updatedVeh));
    }
    notifyListeners();
  }

  void updateTripAssignment(TripModel updated) {
    final index = _trips.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      _trips[index] = updated;
      notifyListeners();
      _runWrite(() => _repository.upsertTrip(updated));
    }
  }

  void cancelTripAssignment(String tripId) {
    final index = _trips.indexWhere((t) => t.id == tripId);
    if (index != -1) {
      final updated = _trips[index].copyWith(
        status: TripStatus.cancelled,
        progressPercent: 0,
      );
      _trips[index] = updated;
      _runWrite(() => _repository.upsertTrip(updated));
      final vIdx = _vehicles.indexWhere((v) => v.id == updated.vehicleId);
      if (vIdx != -1 &&
          (_vehicles[vIdx].status == VehicleStatus.assigned ||
              _vehicles[vIdx].status == VehicleStatus.onTrip)) {
        final hasOtherOngoing = _trips.any(
          (t) =>
              t.id != updated.id &&
              t.vehicleId == updated.vehicleId &&
              t.status.isOngoing,
        );
        if (!hasOtherOngoing) {
          final updatedVeh =
              _vehicles[vIdx].copyWith(status: VehicleStatus.available);
          _vehicles[vIdx] = updatedVeh;
          _runWrite(() => _repository.upsertVehicle(updatedVeh));
        }
      }
      notifyListeners();
    }
  }

  // Disposal Verification
  void verifyDisposal({
    required String tripId,
    required DisposalVerificationStatus status,
    required String remarks,
  }) {
    final index = _trips.indexWhere((t) => t.id == tripId);
    if (index != -1) {
      final current = _trips[index];
      final updated = current.copyWith(
        verificationStatus: status,
        verificationRemarks: remarks,
        status: status == DisposalVerificationStatus.approved
            ? TripStatus.completed
            : current.status,
        completedAt: status == DisposalVerificationStatus.approved
            ? (current.completedAt ?? DateTime.now())
            : current.completedAt,
        progressPercent: status == DisposalVerificationStatus.approved
            ? 100
            : current.progressPercent,
      );
      _trips[index] = updated;
      _runWrite(() => _repository.upsertTrip(updated));
      if (status == DisposalVerificationStatus.approved) {
        final vIdx = _vehicles.indexWhere((v) => v.id == updated.vehicleId);
        if (vIdx != -1 &&
            (_vehicles[vIdx].status == VehicleStatus.assigned ||
                _vehicles[vIdx].status == VehicleStatus.onTrip)) {
          final hasOtherOngoing = _trips.any(
            (t) =>
                t.id != updated.id &&
                t.vehicleId == updated.vehicleId &&
                t.status.isOngoing,
          );
          if (!hasOtherOngoing) {
            final updatedVeh =
                _vehicles[vIdx].copyWith(status: VehicleStatus.available);
            _vehicles[vIdx] = updatedVeh;
            _runWrite(() => _repository.upsertVehicle(updatedVeh));
          }
        }
      }
      notifyListeners();
    }
  }

  // Alerts
  void resolveAlert({
    required String alertId,
    required String remarks,
  }) {
    final index = _alerts.indexWhere((a) => a.id == alertId);
    if (index != -1) {
      final updated = _alerts[index].copyWith(
        isResolved: true,
        resolutionRemarks: remarks,
        resolvedAt: DateTime.now(),
      );
      _alerts[index] = updated;
      notifyListeners();
      _runWrite(() => _repository.updateAlert(updated));
    }
  }

  // Settings
  void updateSettings({
    required String panchayatName,
    required String panchayatCode,
    required String district,
    required String adminName,
    required String adminEmail,
    required String adminPhone,
    required bool notifyCriticalAlerts,
    required bool notifyDisposalPending,
    required bool notifyMaintenanceReminders,
    required bool notifyDailyDigest,
  }) {
    _panchayatName = panchayatName;
    _panchayatCode = panchayatCode;
    _district = district;
    _adminName = adminName;
    _adminEmail = adminEmail;
    _adminPhone = adminPhone;
    _notifyCriticalAlerts = notifyCriticalAlerts;
    _notifyDisposalPending = notifyDisposalPending;
    _notifyMaintenanceReminders = notifyMaintenanceReminders;
    _notifyDailyDigest = notifyDailyDigest;
    notifyListeners();
    _runWrite(
      () => _repository.updatePanchayatInfo(
        panchayatId: panchayatId,
        name: panchayatName,
        code: panchayatCode,
        district: district,
        contactName: adminName,
        contactPhone: adminPhone,
        contactEmail: adminEmail,
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  void dispose() {
    _disposed = true;
    stopRealtime();
    super.dispose();
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}
