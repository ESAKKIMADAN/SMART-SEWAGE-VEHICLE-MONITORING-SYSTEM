import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/backend_config.dart';
import '../core/l10n/app_strings.dart';
import '../core/utils/geo_utils.dart';
import '../core/utils/trip_state_machine.dart';
import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/gps_point_model.dart';
import '../models/sync_queue_item.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';
import 'driver_backend_repository.dart';
import 'gps_tracking_service.dart';
import 'local_driver_repository.dart';
import 'offline_sync_service.dart';
import 'supabase_driver_repository.dart';

/// Central state & workflow coordinator for Developer 2: Driver Mobile App.
class DriverStore extends ChangeNotifier {
  DriverStore({
    required SharedPreferences prefs,
    required DriverBackendRepository repository,
    OfflineSyncService? syncService,
    GpsTrackingService? gpsService,
    BackendConfig config = const BackendConfig(),
  })  : _prefs = prefs,
        _repository = repository,
        _syncService = syncService ?? OfflineSyncService(prefs),
        _gpsService = gpsService ?? GpsTrackingService(config: config),
        _config = config,
        _language = prefs.getString(_prefLanguage) == AppLanguage.tamil.name
            ? AppLanguage.tamil
            : AppLanguage.english;

  static const String _prefSupabaseUrl = 'driver_supabase_url';
  static const String _prefSupabaseAnonKey = 'driver_supabase_anon_key';
  static const String _prefLanguage = 'driver_app_language';

  final SharedPreferences _prefs;
  DriverBackendRepository _repository;
  final OfflineSyncService _syncService;
  final GpsTrackingService _gpsService;
  BackendConfig _config;
  AppLanguage _language;

  bool _isSignedIn = false;
  bool _isBusy = false;
  bool _creatingTrip = false;
  String? _errorMessage;
  String? _statusMessage;

  DriverModel? _driver;
  VehicleModel? _vehicle;
  List<TripModel> _trips = const [];
  Map<String, DisposalLocationModel> _disposalLocations = const {};
  List<AlertModel> _alerts = const [];

  bool _isTrackingLive = false;
  bool _useSimulation = false;
  GpsPointModel? _currentGps;
  final List<GpsPointModel> _recentGpsTrail = [];
  DateTime? _lastBackendGpsSyncAt;
  String? _gpsWarning;

  Timer? _realtimeTimer;
  Timer? _realtimeDebounce;
  VoidCallback? _stopListening;
  bool _disposed = false;

  AppLanguage get language => _language;
  AppStrings get strings => AppStrings(_language);
  BackendConfig get config => _config;
  DriverBackendRepository get repository => _repository;
  bool get isSignedIn => _isSignedIn;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  String? get statusMessage => _statusMessage;
  DriverModel? get driver => _driver;
  VehicleModel? get vehicle => _vehicle;
  List<TripModel> get trips => _trips;
  Map<String, DisposalLocationModel> get disposalLocations => _disposalLocations;
  List<AlertModel> get alerts => _alerts;
  int get pendingSyncCount => _syncService.pendingCount;
  bool get isTrackingLive => _isTrackingLive;
  bool get useSimulation => _useSimulation;
  GpsPointModel? get currentGps => _currentGps;
  List<GpsPointModel> get recentGpsTrail => List.unmodifiable(_recentGpsTrail);
  String? get gpsWarning => _gpsWarning;

  TripModel? get activeTrip {
    for (final t in _trips) {
      if (t.status.isOngoing) return t;
    }
    return null;
  }

  bool get hasOpenTrip => activeTrip != null;

  List<TripModel> get pastTrips =>
      _trips.where((t) => !t.status.isOngoing).toList();

  DisposalLocationModel? get activeDisposalLocation {
    final trip = activeTrip;
    if (trip == null) return null;
    return _disposalLocations[trip.disposalLocationId];
  }

  double? get distanceToDisposalMeters {
    final gps = _currentGps;
    final loc = activeDisposalLocation;
    if (gps == null || loc == null) return null;
    return GeoUtils.distanceMeters(
      latitudeA: gps.latitude,
      longitudeA: gps.longitude,
      latitudeB: loc.latitude,
      longitudeB: loc.longitude,
    );
  }

  void clearMessages() {
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (_language == language) return;
    _language = language;
    await _prefs.setString(_prefLanguage, language.name);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    await setLanguage(
      _language == AppLanguage.english
          ? AppLanguage.tamil
          : AppLanguage.english,
    );
  }

  static BackendConfig loadSavedBackendConfig(SharedPreferences prefs) {
    final url = prefs.getString(_prefSupabaseUrl);
    final anonKey = prefs.getString(_prefSupabaseAnonKey);
    return BackendConfig(
      supabaseUrl: (url != null && url.isNotEmpty)
          ? url
          : BackendConfig.defaultSupabaseUrl,
      supabaseAnonKey: (anonKey != null && anonKey.isNotEmpty)
          ? anonKey
          : BackendConfig.defaultSupabaseAnonKey,
    );
  }

  Future<void> configureBackend({
    required String supabaseUrl,
    required String supabaseAnonKey,
    required bool useSupabase,
  }) async {
    _setBusy(true);
    try {
      await _prefs.setString(_prefSupabaseUrl, supabaseUrl.trim());
      await _prefs.setString(_prefSupabaseAnonKey, supabaseAnonKey.trim());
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
        } catch (_) {}
        _repository = SupabaseDriverRepository(Supabase.instance.client);
        _statusMessage = 'Connected to Supabase Live Backend.';
      } else {
        _repository = LocalDriverRepository(_prefs);
        _statusMessage = 'Switched to Local Demo Backend.';
      }
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to configure backend: $e';
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> signInWithPlateAndPin({
    required String vehicleNumber,
    required String pin,
  }) async {
    _setBusy(true);
    try {
      final driverId = await _repository.signInWithPlateAndPin(
        vehicleNumber: vehicleNumber,
        pin: pin,
      );
      await _loadBundle(driverId: driverId);
      _isSignedIn = true;
      _startRealtime();
      _statusMessage =
          'Signed in (${_vehicle?.registrationNumber ?? vehicleNumber}).';
      _errorMessage = null;
      if (hasOpenTrip) {
        unawaited(_startTrackingSafely());
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Bad state: ', '');
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    _stopRealtime();
    await stopLiveTracking();
    await _repository.signOut();
    _isSignedIn = false;
    _driver = null;
    _vehicle = null;
    _trips = const [];
    _disposalLocations = const {};
    _alerts = const [];
    _currentGps = null;
    _recentGpsTrail.clear();
    _gpsWarning = null;
    _statusMessage = 'Signed out.';
    notifyListeners();
  }

  /// Step 2 & 3: Driver creates a new trip and starts journey + GPS.
  /// Enforces: only one open trip allowed, and double-tap protection.
  Future<bool> createAndStartTrip({
    required String pickupAddress,
    required String customerPhone,
    required String disposalLocationId,
  }) async {
    if (_creatingTrip) return false;
    if (hasOpenTrip) {
      _errorMessage = 'Complete your current open trip before starting a new one.';
      notifyListeners();
      return false;
    }

    final cleanAddress = pickupAddress.trim();
    final cleanPhone = customerPhone.trim();
    if (cleanAddress.isEmpty) {
      _errorMessage = 'Enter pickup address.';
      notifyListeners();
      return false;
    }
    if (cleanPhone.length < 10) {
      _errorMessage = 'Enter a valid 10-digit customer phone.';
      notifyListeners();
      return false;
    }
    final fstp = _disposalLocations[disposalLocationId];
    if (fstp == null) {
      _errorMessage = 'Select an FSTP disposal site.';
      notifyListeners();
      return false;
    }

    final drv = _driver;
    final veh = _vehicle;
    if (drv == null || veh == null) {
      _errorMessage = 'Driver or vehicle profile not loaded.';
      notifyListeners();
      return false;
    }

    _creatingTrip = true;
    _setBusy(true);
    try {
      final now = DateTime.now();
      final tripId = 'trip-${now.millisecondsSinceEpoch}';
      final tripCode =
          'TRP-${now.millisecondsSinceEpoch.toString().substring(7)}';
      final newTrip = TripModel(
        id: tripId,
        panchayatId: drv.panchayatId,
        tripCode: tripCode,
        vehicleId: veh.id,
        vehicleNumber: veh.registrationNumber,
        driverId: drv.id,
        driverName: drv.name,
        collectionAddress: cleanAddress,
        customerPhone: cleanPhone,
        disposalLocationId: fstp.id,
        disposalLocationName: fstp.name,
        scheduledAt: now,
        startedAt: now,
        status: TripStatus.journeyStarted,
      );

      final created = await _repository.createTrip(newTrip);
      _trips = [created, ..._trips];
      _vehicle = veh.copyWith(status: VehicleStatus.onTrip);
      unawaited(_persistVehicleStatus(VehicleStatus.onTrip));
      unawaited(_startTrackingSafely());
      _errorMessage = null;
      _statusMessage = 'Trip ${created.tripCode} started. GPS tracking active.';
      return true;
    } catch (e) {
      _errorMessage = 'Could not start trip: $e';
      return false;
    } finally {
      _creatingTrip = false;
      _setBusy(false);
    }
  }

  /// Steps 4, 5, 8: Advance trip status sequentially.
  Future<bool> advanceTripStatus(TripStatus next) async {
    final trip = activeTrip;
    if (trip == null) return false;

    final error = TripStateMachine.validateTransition(trip, next);
    if (error != null) {
      _errorMessage = error;
      notifyListeners();
      return false;
    }

    final updated = TripStateMachine.applyTransition(trip, next);
    _trips = _trips.map((t) => t.id == updated.id ? updated : t).toList();

    VehicleStatus? nextVehicleStatus;
    if (next == TripStatus.completed) {
      nextVehicleStatus = VehicleStatus.available;
      if (_vehicle != null) {
        _vehicle = _vehicle!.copyWith(status: nextVehicleStatus);
      }
      await stopLiveTracking();
    }

    await _persistTripAndVehicle(updated, nextVehicleStatus);
    _errorMessage = null;
    _statusMessage = 'Trip ${updated.tripCode}: ${updated.status.label}';
    notifyListeners();
    return true;
  }

  Future<void> refreshData() async {
    if (!_isSignedIn) return;
    _setBusy(true);
    try {
      await syncPendingQueue(silent: true);
      await _loadBundle(driverId: _driver?.id);
      _errorMessage = null;
      _statusMessage = 'Synced latest data.';
    } catch (e) {
      _errorMessage = 'Could not refresh: $e';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _loadBundle({String? driverId}) async {
    final bundle = await _repository.fetchDriverBundle(driverId: driverId);
    _driver = bundle.driver;
    _vehicle = bundle.vehicle;
    _trips = bundle.trips;
    _disposalLocations = bundle.disposalLocationsById;
    _alerts = bundle.alerts;
  }

  Future<void> _startTrackingSafely() async {
    final supportsLiveGps = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!supportsLiveGps) {
      await startLiveTracking(simulated: true);
      return;
    }
    await startLiveTracking(simulated: false);
    if (_disposed) return;
    if (!_isTrackingLive) {
      _gpsWarning =
          'GPS or location permission is off. Enable location for accurate tracking.';
      notifyListeners();
    }
  }

  Future<void> startLiveTracking({bool simulated = false}) async {
    final drv = _driver;
    final veh = _vehicle;
    if (drv == null || veh == null) return;

    await stopLiveTracking();
    _useSimulation = simulated;

    if (simulated) {
      _isTrackingLive = true;
      _gpsWarning = null;
      notifyListeners();
      return;
    }

    try {
      await _gpsService.startTracking(
        panchayatId: drv.panchayatId,
        tripId: activeTrip?.id,
        vehicleId: veh.id,
        driverId: drv.id,
        onPoint: (point) => unawaited(_recordGpsPoint(point)),
        onError: (err) {
          _gpsWarning = err.toString().replaceFirst('Bad state: ', '');
          _isTrackingLive = false;
          notifyListeners();
        },
      );
      _isTrackingLive = true;
      _gpsWarning = null;
    } catch (err) {
      _gpsWarning = err.toString().replaceFirst('Bad state: ', '');
      _isTrackingLive = false;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> stopLiveTracking() async {
    await _gpsService.stopTracking();
    _isTrackingLive = false;
    if (!_disposed) notifyListeners();
  }

  Future<void> _recordGpsPoint(
    GpsPointModel point, {
    bool forceSync = false,
  }) async {
    _currentGps = point;
    _recentGpsTrail.insert(0, point);
    if (_recentGpsTrail.length > 60) {
      _recentGpsTrail.removeRange(60, _recentGpsTrail.length);
    }
    notifyListeners();

    final now = DateTime.now();
    final shouldSync = forceSync ||
        _lastBackendGpsSyncAt == null ||
        now.difference(_lastBackendGpsSyncAt!).inSeconds >=
            _config.gpsIntervalSeconds;
    if (!shouldSync) return;

    _lastBackendGpsSyncAt = now;
    try {
      await _repository.insertGpsLog(point);
      await _repository.updateVehicleLocation(
        vehicleId: point.vehicleId,
        latitude: point.latitude,
        longitude: point.longitude,
        updatedAt: point.recordedAt,
      );
    } catch (_) {
      await _syncService.enqueue(SyncOperationType.gpsLog, point.toJson());
    }
  }

  Future<bool> reportStoppageOrProblem({
    required AlertType type,
    required AlertSeverity severity,
    required String message,
  }) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Enter a description of the stoppage or problem.';
      notifyListeners();
      return false;
    }
    final drv = _driver;
    if (drv == null) return false;

    final alert = AlertModel(
      id: 'alt-${DateTime.now().millisecondsSinceEpoch}',
      panchayatId: drv.panchayatId,
      type: type,
      severity: severity,
      vehicleNumber:
          _vehicle?.registrationNumber ?? drv.assignedVehicleNumber ?? 'UNKNOWN',
      tripCode: activeTrip?.tripCode,
      driverName: drv.name,
      message: trimmed,
      latitude: _currentGps?.latitude ?? _vehicle?.lastKnownLat,
      longitude: _currentGps?.longitude ?? _vehicle?.lastKnownLng,
      createdAt: DateTime.now(),
    );

    _alerts = [alert, ..._alerts];
    try {
      await _repository.createAlert(alert);
      _statusMessage = '${type.label} reported.';
    } catch (_) {
      await _syncService.enqueue(SyncOperationType.alertCreate, alert.toJson());
      _statusMessage = 'Offline: ${type.label} queued for sync.';
    }
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  Future<void> syncPendingQueue({bool silent = false}) async {
    final result = await _syncService.flush(_repository);
    if (!silent) {
      _statusMessage = result.remaining == 0
          ? 'Synced ${result.flushed} queued item(s).'
          : 'Synced ${result.flushed}; ${result.remaining} still pending.';
      notifyListeners();
    }
  }

  Future<void> _persistVehicleStatus(VehicleStatus status) async {
    final veh = _vehicle;
    if (veh == null) return;
    try {
      await _repository.updateVehicleLocation(
        vehicleId: veh.id,
        latitude: _currentGps?.latitude ?? veh.lastKnownLat ?? 0,
        longitude: _currentGps?.longitude ?? veh.lastKnownLng ?? 0,
        updatedAt: DateTime.now(),
        status: status,
      );
    } catch (_) {}
  }

  Future<void> _persistTripAndVehicle(
    TripModel trip,
    VehicleStatus? vehicleStatus,
  ) async {
    try {
      await _repository.updateTrip(trip);
      if (vehicleStatus != null && _vehicle != null) {
        await _persistVehicleStatus(vehicleStatus);
      }
    } catch (_) {
      await _syncService.enqueue(SyncOperationType.tripUpdate, trip.toJson());
    }
  }

  void _startRealtime() {
    _stopRealtime();
    final panchayatId = _driver?.panchayatId;
    if (!_repository.isRemote || panchayatId == null || panchayatId.isEmpty) {
      return;
    }
    _realtimeTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_silentRefresh()),
    );
    _stopListening = _repository.listenForChanges(
      panchayatId: panchayatId,
      onChange: () {
        _realtimeDebounce ??= Timer(const Duration(seconds: 2), () {
          _realtimeDebounce = null;
          unawaited(_silentRefresh());
        });
      },
    );
  }

  void _stopRealtime() {
    _realtimeTimer?.cancel();
    _realtimeDebounce?.cancel();
    _realtimeDebounce = null;
    _stopListening?.call();
    _realtimeTimer = null;
    _stopListening = null;
  }

  Future<void> _silentRefresh() async {
    if (!_isSignedIn || _disposed) return;
    try {
      await syncPendingQueue(silent: true);
      await _loadBundle(driverId: _driver?.id);
      if (!_disposed) notifyListeners();
    } catch (_) {}
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopRealtime();
    _gpsService.stopTracking();
    super.dispose();
  }
}
