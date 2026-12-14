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
import 'vehicle_ml_service.dart';

/// Result of validating a GPS coordinate against an authorized disposal site.
class GeofenceCheckResult {
  const GeofenceCheckResult({
    required this.location,
    required this.distanceMeters,
    required this.isInside,
  });

  final DisposalLocationModel location;
  final double distanceMeters;
  final bool isInside;
}

/// Central state & business logic coordinator for the Driver Android APK.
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
  String? _errorMessage;
  String? _statusMessage;

  DriverModel? _driver;
  VehicleModel? _vehicle;
  List<TripModel> _trips = const [];
  Map<String, DisposalLocationModel> _disposalLocations = const {};
  List<AlertModel> _alerts = const [];
  String? _selectedTripId;

  bool _isTrackingLive = false;
  bool _useSimulation = false;
  GpsPointModel? _currentGps;
  final List<GpsPointModel> _recentGpsTrail = [];
  DateTime? _lastBackendGpsSyncAt;
  bool _stoppageWarningActive = false;
  MlVerificationResult? _lastMlVerification;
  Uint8List? _lastSamplePhotoBytes;
  Timer? _realtimeTimer;
  Timer? _realtimeDebounce;
  VoidCallback? _stopListening;
  bool _disposed = false;

  // Getters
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
  bool get stoppageWarningActive => _stoppageWarningActive;
  MlVerificationResult? get lastMlVerification => _lastMlVerification;
  Uint8List? get lastSamplePhotoBytes => _lastSamplePhotoBytes;

  List<TripModel> get scheduledTrips =>
      _trips.where((t) => t.status.isOngoing).toList();

  List<TripModel> get completedTrips =>
      _trips.where((t) => !t.status.isOngoing).toList();

  int get stoppedSeconds => _gpsService.currentStoppedSeconds(DateTime.now());

  TripModel? get activeTrip {
    if (_trips.isEmpty) return null;
    if (_selectedTripId != null) {
      for (final t in _trips) {
        if (t.id == _selectedTripId) return t;
      }
    }
    for (final t in _trips) {
      if (t.status.isOngoing) return t;
    }
    return _trips.first;
  }

  DisposalLocationModel? get activeDisposalLocation {
    final trip = activeTrip;
    if (trip == null) return null;
    return _disposalLocations[trip.disposalLocationId];
  }

  /// Distance & geofence status against the active trip's disposal location.
  GeofenceCheckResult? get activeDisposalGeofence {
    final gps = _currentGps;
    final disposal = activeDisposalLocation;
    if (gps == null || disposal == null) return null;
    final dist = GeoUtils.distanceMeters(
      latitudeA: gps.latitude,
      longitudeA: gps.longitude,
      latitudeB: disposal.latitude,
      longitudeB: disposal.longitude,
    );
    return GeofenceCheckResult(
      location: disposal,
      distanceMeters: dist,
      isInside: dist <= disposal.geofenceRadiusMeters,
    );
  }

  /// Distance in meters from current GPS to the active trip's client house.
  double? get distanceToCollectionMeters {
    final gps = _currentGps;
    final trip = activeTrip;
    if (gps == null ||
        trip == null ||
        trip.collectionLat == null ||
        trip.collectionLng == null) {
      return null;
    }
    return GeoUtils.distanceMeters(
      latitudeA: gps.latitude,
      longitudeA: gps.longitude,
      latitudeB: trip.collectionLat!,
      longitudeB: trip.collectionLng!,
    );
  }

  /// True only when the vehicle GPS is inside the client house geofence.
  bool get isAtClientLocation {
    final trip = activeTrip;
    final dist = distanceToCollectionMeters;
    if (trip == null || dist == null) return false;
    return dist <= trip.collectionGeofenceMeters;
  }

  /// True only when the vehicle GPS is inside the allocated disposal geofence.
  bool get isAtDisposalLocation => activeDisposalGeofence?.isInside ?? false;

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

  void selectTrip(String tripId) {
    _selectedTripId = tripId;
    notifyListeners();
  }

  /// Loads saved Supabase configuration from SharedPreferences if present.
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

  /// Updates Supabase credentials at runtime and switches backend mode.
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
        } catch (_) {
          // Supabase throws if already initialized; reuse active instance.
        }
        _repository = SupabaseDriverRepository(Supabase.instance.client);
        _statusMessage = 'Switched to Supabase Live Backend.';
      } else {
        _repository = LocalDriverRepository(_prefs);
        _statusMessage = 'Switched to Local Persistent Backend.';
      }
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to configure backend: $e';
    } finally {
      _setBusy(false);
    }
  }

  /// Signs in using scanned/entered vehicle number plate and driver PIN.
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
      _statusMessage = 'Signed in (${vehicle?.registrationNumber ?? vehicleNumber}).';
      _errorMessage = null;
      unawaited(_tryInitialGpsFix());
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Bad state: ', '');
      return false;
    } finally {
      _setBusy(false);
    }
  }

  /// Extracts a vehicle registration plate from a scanned camera image.
  Future<String?> scanPlateFromImage(
    Uint8List imageBytes, {
    String? fallbackText,
  }) {
    return VehicleMlService.scanNumberPlate(
      imageBytes,
      fallbackText: fallbackText,
    );
  }

  /// Signs in to the configured backend and fetches driver, vehicle, and trips.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final driverId = await _repository.signIn(
        email: email,
        password: password,
      );
      await _loadBundle(driverId: driverId);
      _isSignedIn = true;
      _startRealtime();
      _statusMessage = 'Signed in via ${_repository.backendLabel}.';
      _errorMessage = null;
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
    _selectedTripId = null;
    _lastMlVerification = null;
    _statusMessage = 'Signed out.';
    notifyListeners();
  }

  /// Starts a scheduled work trip, records start GPS coordinates, opens the
  /// map immediately, and upgrades start coordinates if a fresh live GPS fix
  /// arrives right after.
  Future<bool> startWorkTrip(TripModel trip) async {
    final hadLiveFix = _currentGps != null && !_currentGps!.isSimulated;
    final startLat = _currentGps?.latitude ?? _vehicle?.lastKnownLat;
    final startLng = _currentGps?.longitude ?? _vehicle?.lastKnownLng;
    final tripWithStart = trip.copyWith(
      startLat: trip.startLat ?? startLat,
      startLng: trip.startLng ?? startLng,
    );

    final ok = await transitionTrip(tripWithStart, TripStatus.started);
    if (!ok) return false;
    _lastMlVerification = null;
    unawaited(
      _refreshStartAndTrack(tripWithStart.id, upgradeStartCoords: !hadLiveFix),
    );
    return true;
  }

  Future<void> _refreshStartAndTrack(
    String tripId, {
    required bool upgradeStartCoords,
  }) async {
    await _tryInitialGpsFix(timeout: const Duration(seconds: 5));
    if (_useSimulation) return;
    if (upgradeStartCoords &&
        _currentGps != null &&
        !_currentGps!.isSimulated) {
      final idx = _trips.indexWhere((t) => t.id == tripId);
      if (idx >= 0) {
        final updated = _trips[idx].copyWith(
          startLat: _currentGps!.latitude,
          startLng: _currentGps!.longitude,
        );
        _trips = _trips.map((t) => t.id == tripId ? updated : t).toList();
        await _persistTripAndVehicle(updated, null);
        notifyListeners();
      }
    }
    if (_useSimulation) return;
    await _startTrackingSafely();
  }

  Future<void> _tryInitialGpsFix({
    Duration timeout = const Duration(seconds: 6),
  }) async {
    if (_useSimulation) return;
    final drv = _driver;
    final veh = _vehicle;
    if (drv == null || veh == null) return;
    final supportsLiveGps = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!supportsLiveGps) return;

    try {
      final point = await _gpsService.captureCurrentPoint(
        panchayatId: drv.panchayatId,
        tripId: activeTrip?.id,
        vehicleId: veh.id,
        driverId: drv.id,
        timeLimit: timeout,
      );
      if (_useSimulation) return;
      await _recordGpsPoint(point, forceSync: true);
    } catch (_) {
      // Keep last known coordinates if permission denied or GPS unavailable.
    }
  }

  Future<void> _startTrackingSafely() async {
    final supportsLiveGps = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    await startLiveTracking(simulated: !supportsLiveGps);
    if (!_isTrackingLive) {
      await startLiveTracking(simulated: true);
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Marks client collection/drop work as done ONLY if driver is at the client
  /// house coordinates. Moves trip to transit toward the allocated disposal site.
  Future<bool> markCustomerWorkDone(TripModel trip) async {
    if (!isAtClientLocation) {
      final dist = distanceToCollectionMeters;
      _errorMessage = dist == null
          ? 'Waiting for GPS fix at client house location.'
          : 'You have not reached the client house (${GeoUtils.formatDistance(dist)} away, must be within ${trip.collectionGeofenceMeters.round()} m).';
      notifyListeners();
      return false;
    }

    if (trip.status == TripStatus.started) {
      final collected = await transitionTrip(
        trip,
        TripStatus.collectionCompleted,
      );
      if (!collected) return false;
      final latest = activeTrip ?? trip;
      return transitionTrip(latest, TripStatus.inTransit);
    }
    if (trip.status == TripStatus.collectionCompleted) {
      return transitionTrip(trip, TripStatus.inTransit);
    }
    return false;
  }

  /// Marks arrival at the allocated disposal/release place ONLY when GPS is
  /// inside that disposal site's geofence.
  Future<bool> markReachedDisposalPlace(TripModel trip) async {
    if (!isAtDisposalLocation) {
      final geofence = activeDisposalGeofence;
      _errorMessage = geofence == null
          ? 'Waiting for GPS fix at allocated release place.'
          : 'Reach ${geofence.location.name} first (${GeoUtils.formatDistance(geofence.distanceMeters)} away, limit ${geofence.location.geofenceRadiusMeters.round()} m).';
      notifyListeners();
      return false;
    }
    return transitionTrip(trip, TripStatus.disposalPending);
  }

  /// Completes the trip ONLY when at the allocated disposal site with a
  /// live ML-verified photo.
  Future<bool> finishTrip(TripModel trip) async {
    if (!isAtDisposalLocation) {
      final geofence = activeDisposalGeofence;
      _errorMessage = geofence == null
          ? 'GPS check failed: must be at allocated release place to finish.'
          : 'Cannot finish outside ${geofence.location.name} (${GeoUtils.formatDistance(geofence.distanceMeters)} away).';
      notifyListeners();
      return false;
    }
    if (!trip.hasDisposalPhoto || !trip.mlVerified) {
      _errorMessage =
          'Take and ML-verify a live photo at the release place before finishing.';
      notifyListeners();
      return false;
    }
    final ok = await transitionTrip(trip, TripStatus.completed);
    if (ok) {
      _lastMlVerification = null;
      _lastSamplePhotoBytes = null;
      notifyListeners();
    }
    return ok;
  }

  Future<void> refreshData() async {
    if (!_isSignedIn) return;
    _setBusy(true);
    try {
      await syncPendingQueue(silent: true);
      await _loadBundle(driverId: _driver?.id);
      _errorMessage = null;
      _statusMessage = 'Synced latest data from ${_repository.backendLabel}.';
    } catch (e) {
      _errorMessage = 'Could not refresh from backend: $e';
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

    if (_currentGps == null &&
        bundle.vehicle?.lastKnownLat != null &&
        bundle.vehicle?.lastKnownLng != null) {
      _currentGps = GpsPointModel(
        panchayatId: bundle.driver.panchayatId,
        tripId: activeTrip?.id,
        vehicleId: bundle.vehicle!.id,
        driverId: bundle.driver.id,
        latitude: bundle.vehicle!.lastKnownLat!,
        longitude: bundle.vehicle!.lastKnownLng!,
        speedMps: 0,
        accuracyMeters: 15,
        heading: 0,
        recordedAt: bundle.vehicle!.lastLocationUpdate ?? DateTime.now(),
        isSimulated: true,
      );
    }
  }

  /// Advances a trip along the 7-stage lifecycle and syncs vehicle status.
  Future<bool> transitionTrip(
    TripModel trip,
    TripStatus targetStatus, {
    bool allowCompletionWithoutPhotoOverride = false,
    String overrideReason = '',
  }) async {
    final validationError = TripStateMachine.validateTransition(
      trip,
      targetStatus,
      allowCompletionWithoutPhotoOverride: allowCompletionWithoutPhotoOverride,
      overrideReason: overrideReason,
    );
    if (validationError != null) {
      _errorMessage = validationError;
      notifyListeners();
      return false;
    }

    final updated = TripStateMachine.applyTransition(
      trip,
      targetStatus,
      allowCompletionWithoutPhotoOverride: allowCompletionWithoutPhotoOverride,
      overrideReason: overrideReason,
    );

    _trips = _trips.map((t) => t.id == updated.id ? updated : t).toList();
    _selectedTripId = updated.id;

    // Keep vehicle status synchronized with trip stage.
    VehicleStatus? nextVehicleStatus;
    if (targetStatus == TripStatus.started) {
      nextVehicleStatus = VehicleStatus.onTrip;
    } else if (targetStatus == TripStatus.completed ||
        targetStatus == TripStatus.cancelled) {
      final hasOtherOngoing =
          _trips.any((t) => t.id != updated.id && t.status.isOngoing);
      nextVehicleStatus =
          hasOtherOngoing ? VehicleStatus.assigned : VehicleStatus.available;
    }
    if (_vehicle != null && nextVehicleStatus != null) {
      _vehicle = _vehicle!.copyWith(status: nextVehicleStatus);
    }

    await _persistTripAndVehicle(updated, nextVehicleStatus);

    if (targetStatus == TripStatus.completed ||
        targetStatus == TripStatus.cancelled) {
      await stopLiveTracking();
    }

    _errorMessage = null;
    _statusMessage = 'Trip ${updated.tripCode} moved to ${updated.status.label}.';
    notifyListeners();
    return true;
  }

  /// Captures a single real GPS fix (or emits a simulated point if enabled).
  Future<GpsPointModel?> captureSingleGpsFix() async {
    final drv = _driver;
    final veh = _vehicle;
    if (drv == null || veh == null) {
      _errorMessage = 'Driver or assigned vehicle is missing.';
      notifyListeners();
      return null;
    }

    _useSimulation = false;
    try {
      final point = await _gpsService.captureCurrentPoint(
        panchayatId: drv.panchayatId,
        tripId: activeTrip?.id,
        vehicleId: veh.id,
        driverId: drv.id,
      );
      await _recordGpsPoint(point, forceSync: true);
      if (activeTrip?.status.isTrackingRequired ?? false) {
        await _startTrackingSafely();
      }
      _errorMessage = null;
      _statusMessage = 'GPS fix captured (${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}).';
      notifyListeners();
      return point;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Bad state: ', '');
      notifyListeners();
      return null;
    }
  }

  Future<void> startLiveTracking({bool simulated = false}) async {
    final drv = _driver;
    final veh = _vehicle;
    if (drv == null || veh == null) {
      _errorMessage = 'Cannot start tracking without an assigned vehicle.';
      notifyListeners();
      return;
    }

    _useSimulation = simulated;
    _stoppageWarningActive = false;

    if (simulated) {
      await _gpsService.stopTracking();
      _isTrackingLive = true;
      _statusMessage = 'Simulated Demo GPS active (live GPS paused).';
      _errorMessage = null;
      notifyListeners();
      return;
    }

    try {
      await _gpsService.startTracking(
        panchayatId: drv.panchayatId,
        tripId: activeTrip?.id,
        vehicleId: veh.id,
        driverId: drv.id,
        onPoint: (point) => _recordGpsPoint(point),
        onError: (err) {
          _errorMessage = 'GPS stream error: $err';
          notifyListeners();
        },
      );
      _isTrackingLive = true;
      _errorMessage = null;
      _statusMessage = 'Live device GPS tracking started.';
      notifyListeners();
    } catch (e) {
      _isTrackingLive = false;
      _errorMessage = e.toString().replaceFirst('Bad state: ', '');
      notifyListeners();
    }
  }

  Future<void> stopLiveTracking() async {
    await _gpsService.stopTracking();
    _isTrackingLive = false;
    _stoppageWarningActive = false;
    notifyListeners();
  }

  /// Injects a simulated GPS update (used for Demo / geofence testing) and stops
  /// live hardware GPS stream so real GPS does not overwrite simulated position.
  Future<void> emitSimulatedPoint({
    required double latitude,
    required double longitude,
    required double speedMps,
    DateTime? timestamp,
  }) async {
    final drv = _driver;
    final veh = _vehicle;
    if (drv == null || veh == null) return;

    if (!_useSimulation) {
      await startLiveTracking(simulated: true);
    }

    final point = GpsPointModel(
      panchayatId: drv.panchayatId,
      tripId: activeTrip?.id,
      vehicleId: veh.id,
      driverId: drv.id,
      latitude: latitude,
      longitude: longitude,
      speedMps: speedMps,
      accuracyMeters: 6.0,
      heading: 45.0,
      recordedAt: timestamp ?? DateTime.now(),
      isSimulated: true,
    );
    await _recordGpsPoint(point, forceSync: true);
    notifyListeners();
  }

  Future<void> _recordGpsPoint(
    GpsPointModel point, {
    bool forceSync = false,
  }) async {
    if (_useSimulation && !point.isSimulated) return;
    _currentGps = point;
    _recentGpsTrail.insert(0, point);
    if (_recentGpsTrail.length > 50) {
      _recentGpsTrail.removeLast();
    }

    if (_vehicle != null) {
      _vehicle = _vehicle!.copyWith(
        lastKnownLat: point.latitude,
        lastKnownLng: point.longitude,
        lastLocationUpdate: point.recordedAt,
      );
    }

    // Evaluate automatic stoppage detection during an active trip.
    final trip = activeTrip;
    final isTripActive = trip != null && trip.status.isTrackingRequired;
    final triggeredStoppage = _gpsService.checkUnexpectedStoppage(
      speedMps: point.speedMps,
      timestamp: point.recordedAt,
      isTripActive: isTripActive,
    );
    if (triggeredStoppage && trip != null) {
      _stoppageWarningActive = true;
      await reportStoppageOrProblem(
        type: AlertType.unexpectedStoppage,
        severity: AlertSeverity.warning,
        message:
            'Automatic stoppage detected: vehicle stationary for ${_config.stoppageThresholdSeconds}s during trip ${trip.tripCode}.',
      );
    } else if (point.speedMps >= _config.stoppageSpeedThresholdMps) {
      _stoppageWarningActive = false;
    }

    final shouldSync = forceSync ||
        _lastBackendGpsSyncAt == null ||
        point.recordedAt.difference(_lastBackendGpsSyncAt!).inSeconds >=
            _config.gpsIntervalSeconds;

    if (!shouldSync) {
      notifyListeners();
      return;
    }

    _lastBackendGpsSyncAt = point.recordedAt;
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
      await _syncService.enqueue(SyncOperationType.vehicleLocation, {
        'vehicle_id': point.vehicleId,
        'latitude': point.latitude,
        'longitude': point.longitude,
        'updated_at': point.recordedAt.toIso8601String(),
      });
    }
    notifyListeners();
  }

  /// Records live camera ML + OCR + anti-spoof verification (and optionally
  /// uploads a client-presentation sample disposal picture so Admin & Super Admin
  /// reflect the verified image live).
  Future<bool> completeLiveScannerVerification({
    required TripModel trip,
    required MlVerificationResult mlResult,
    Uint8List? samplePhotoBytes,
    String? samplePhotoFileName,
  }) async {
    final gps = _currentGps;
    if (gps == null) {
      _errorMessage =
          'No GPS fix available. Capture GPS location before verifying vehicle.';
      notifyListeners();
      return false;
    }

    final disposal = _disposalLocations[trip.disposalLocationId];
    bool outsideGeofence = false;
    double? distanceMeters;
    if (disposal != null) {
      distanceMeters = GeoUtils.distanceMeters(
        latitudeA: gps.latitude,
        longitudeA: gps.longitude,
        latitudeB: disposal.latitude,
        longitudeB: disposal.longitude,
      );
      outsideGeofence = distanceMeters > disposal.geofenceRadiusMeters;
      if (outsideGeofence) {
        _errorMessage =
            'Outside ${disposal.name} geofence (${GeoUtils.formatDistance(distanceMeters)} away, limit ${disposal.geofenceRadiusMeters.round()} m). Move inside authorized site first.';
        notifyListeners();
        return false;
      }
    }

    _lastMlVerification = mlResult;
    if (!mlResult.isFullyVerified) {
      _errorMessage = mlResult.summary;
      notifyListeners();
      return false;
    }

    _setBusy(true);
    try {
      final now = DateTime.now();
      final matchedPlate =
          mlResult.detectedPlate ?? _vehicle?.registrationNumber ?? trip.vehicleNumber;
      var auditRef = 'live-scanner://$matchedPlate/${now.millisecondsSinceEpoch}';
      var sampleTitle = 'LIVE-SCANNER-$matchedPlate';
      var verificationStatus = DisposalVerificationStatus.approved;

      if (samplePhotoBytes != null && samplePhotoBytes.isNotEmpty) {
        _lastSamplePhotoBytes = samplePhotoBytes;
        final fileName = samplePhotoFileName ?? 'sample_disposal.jpg';
        sampleTitle = fileName;
        verificationStatus = DisposalVerificationStatus.pending;
        try {
          auditRef = await _repository.uploadDisposalPhoto(
            tripId: trip.id,
            panchayatId: trip.panchayatId,
            bytes: samplePhotoBytes,
            fileName: fileName,
          );
        } catch (_) {
          auditRef = 'offline-pending://$fileName';
        }
      }

      var updated = trip.copyWith(
        samplePhotoTitle: sampleTitle,
        disposalPhotoUrl: auditRef,
        photoTimestamp: now,
        photoLat: gps.latitude,
        photoLng: gps.longitude,
        mlVerified: true,
        mlLabels: mlResult.detectedLabels.join(', '),
        mlConfidence: mlResult.confidence,
        verificationStatus: verificationStatus,
        verificationRemarks: mlResult.summary,
      );

      if (updated.status == TripStatus.inTransit) {
        updated = TripStateMachine.applyTransition(
          updated,
          TripStatus.disposalPending,
          now: now,
        );
      }

      _trips = _trips.map((t) => t.id == updated.id ? updated : t).toList();
      await _persistTripAndVehicle(updated, null);

      _errorMessage = null;
      _statusMessage =
          'Live scanner verified vehicle & plate $matchedPlate. Ready to finish.';
      return true;
    } finally {
      _setBusy(false);
    }
  }

  /// Uploads a disposal verification frame with GPS coordinates & timestamp.
  /// Strictly requires ML vehicle + matching number plate + anti-spoof liveness.
  Future<bool> uploadDisposalPhoto({
    required TripModel trip,
    required Uint8List imageBytes,
    required String fileName,
    bool allowOutsideGeofence = false,
  }) async {
    final gps = _currentGps;
    if (gps == null) {
      _errorMessage =
          'No GPS fix available. Capture GPS location before verifying disposal.';
      notifyListeners();
      return false;
    }

    final disposal = _disposalLocations[trip.disposalLocationId];
    bool outsideGeofence = false;
    double? distanceMeters;
    if (disposal != null) {
      distanceMeters = GeoUtils.distanceMeters(
        latitudeA: gps.latitude,
        longitudeA: gps.longitude,
        latitudeB: disposal.latitude,
        longitudeB: disposal.longitude,
      );
      outsideGeofence = distanceMeters > disposal.geofenceRadiusMeters;
      if (outsideGeofence && !allowOutsideGeofence) {
        _errorMessage =
            'Outside ${disposal.name} geofence (${GeoUtils.formatDistance(distanceMeters)} away, limit ${disposal.geofenceRadiusMeters.round()} m). Move inside authorized site or confirm override.';
        notifyListeners();
        return false;
      }
    }

    _setBusy(true);
    try {
      final disposalName =
          disposal?.name ?? trip.disposalLocationName;
      final mlResult = await VehicleMlService.verifyDisposalPhoto(
        imageBytes: imageBytes,
        expectedVehicleNumber:
            _vehicle?.registrationNumber ?? trip.vehicleNumber,
        isInsideDisposalGeofence: !outsideGeofence,
        disposalSiteName: disposalName,
      );
      _lastMlVerification = mlResult;

      if (!mlResult.livenessPassed ||
          !mlResult.vehicleRecognized ||
          !mlResult.plateMatched) {
        _errorMessage = mlResult.summary;
        return false;
      }

      final now = DateTime.now();
      String photoUrl;
      try {
        photoUrl = await _repository.uploadDisposalPhoto(
          tripId: trip.id,
          panchayatId: trip.panchayatId,
          bytes: imageBytes,
          fileName: fileName,
        );
      } catch (_) {
        photoUrl = 'offline-pending://$fileName';
      }

      final remarks = outsideGeofence && distanceMeters != null
          ? 'Verified ${GeoUtils.formatDistance(distanceMeters)} outside geofence (flagged). ${mlResult.summary}'
          : mlResult.summary;

      var updated = trip.copyWith(
        samplePhotoTitle: fileName,
        disposalPhotoUrl: photoUrl,
        photoTimestamp: now,
        photoLat: gps.latitude,
        photoLng: gps.longitude,
        mlVerified: mlResult.isFullyVerified,
        mlLabels: mlResult.detectedLabels.join(', '),
        mlConfidence: mlResult.confidence,
        verificationStatus: DisposalVerificationStatus.pending,
        verificationRemarks: remarks,
      );

      // Advance trip to disposalPending if still in transit / collectionCompleted.
      if (updated.status == TripStatus.inTransit) {
        updated = TripStateMachine.applyTransition(
          updated,
          TripStatus.disposalPending,
          now: now,
        );
      }

      _trips = _trips.map((t) => t.id == updated.id ? updated : t).toList();
      await _persistTripAndVehicle(updated, null);

      if (outsideGeofence && distanceMeters != null) {
        await reportStoppageOrProblem(
          type: AlertType.unauthorisedDisposal,
          severity: AlertSeverity.critical,
          message:
              'Disposal verification for ${trip.tripCode} occurred ${GeoUtils.formatDistance(distanceMeters)} outside authorized site ${disposal?.name ?? trip.disposalLocationName}.',
        );
      }

      _errorMessage = null;
      _statusMessage = 'Vehicle & number plate verified with GPS & timestamp.';
      return true;
    } finally {
      _setBusy(false);
    }
  }

  /// Creates a stoppage or operational problem report linked to current trip & GPS.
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
      vehicleNumber: _vehicle?.registrationNumber ??
          drv.assignedVehicleNumber ??
          'UNKNOWN',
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
      _statusMessage = '${type.label} reported to Panchayat Admin.';
    } catch (_) {
      await _syncService.enqueue(SyncOperationType.alertCreate, alert.toJson());
      _statusMessage = 'Offline: ${type.label} queued for sync.';
    }

    _errorMessage = null;
    notifyListeners();
    return true;
  }

  /// Flushes any locally queued offline updates to the active backend.
  Future<void> syncPendingQueue({bool silent = false}) async {
    final result = await _syncService.flush(_repository);
    if (!silent) {
      _statusMessage = result.remaining == 0
          ? 'Synced ${result.flushed} queued item(s).'
          : 'Synced ${result.flushed} item(s); ${result.remaining} still pending.';
      notifyListeners();
    }
  }

  Future<void> resetLocalDemoData() async {
    if (_repository is LocalDriverRepository) {
      await (_repository as LocalDriverRepository).resetSeedData();
      await _syncService.clearQueue();
      await _loadBundle(driverId: _driver?.id);
      _statusMessage = 'Local demo data reset.';
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> _persistTripAndVehicle(
    TripModel trip,
    VehicleStatus? vehicleStatus,
  ) async {
    try {
      await _repository.updateTrip(trip);
      if (vehicleStatus != null && _vehicle != null) {
        await _repository.updateVehicleLocation(
          vehicleId: _vehicle!.id,
          latitude: _currentGps?.latitude ?? _vehicle!.lastKnownLat ?? 0,
          longitude: _currentGps?.longitude ?? _vehicle!.lastKnownLng ?? 0,
          updatedAt: DateTime.now(),
          status: vehicleStatus,
        );
      }
    } catch (_) {
      await _syncService.enqueue(SyncOperationType.tripUpdate, trip.toJson());
      if (vehicleStatus != null && _vehicle != null) {
        await _syncService.enqueue(SyncOperationType.vehicleLocation, {
          'vehicle_id': _vehicle!.id,
          'latitude': _currentGps?.latitude ?? _vehicle!.lastKnownLat ?? 0,
          'longitude': _currentGps?.longitude ?? _vehicle!.lastKnownLng ?? 0,
          'updated_at': DateTime.now().toIso8601String(),
          'status': vehicleStatus.name,
        });
      }
    }
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  void _startRealtime() {
    _stopRealtime();
    final panchayatId = _driver?.panchayatId;
    if (!_repository.isRemote || panchayatId == null || panchayatId.isEmpty) {
      return;
    }
    _realtimeTimer = Timer.periodic(
      const Duration(seconds: 8),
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
    } catch (_) {
      // Keep last known driver state on background poll failure.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _stopRealtime();
    _gpsService.stopTracking();
    super.dispose();
  }
}
