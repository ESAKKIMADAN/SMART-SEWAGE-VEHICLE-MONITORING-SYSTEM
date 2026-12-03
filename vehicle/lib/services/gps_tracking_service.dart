import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../core/config/backend_config.dart';
import '../models/gps_point_model.dart';

/// Tracks live GPS coordinates via [geolocator] (or simulated points for testing)
/// and detects prolonged stationary periods during active trips.
class GpsTrackingService {
  GpsTrackingService({BackendConfig config = const BackendConfig()})
      : _config = config;

  BackendConfig _config;
  StreamSubscription<Position>? _positionSub;
  DateTime? _stationarySince;
  bool _stoppageAlertTriggeredForEpisode = false;

  bool get isListening => _positionSub != null;
  DateTime? get stationarySince => _stationarySince;

  void updateConfig(BackendConfig config) {
    _config = config;
  }

  /// Ensures device location service is enabled and permission is granted.
  Future<void> ensureLocationPermission() async {
    if (!kIsWeb) {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw StateError(
          'Device GPS / Location Services are turned off. Please enable GPS.',
        );
      }
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Location permission denied by driver.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location permission permanently denied. Enable it in App/Browser Settings.',
      );
    }
  }

  /// Captures a single high-accuracy GPS fix from the device or browser.
  Future<GpsPointModel> captureCurrentPoint({
    required String panchayatId,
    String? tripId,
    required String vehicleId,
    required String driverId,
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    await ensureLocationPermission();
    final position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: timeLimit,
      ),
    );
    return _fromPosition(
      position,
      panchayatId: panchayatId,
      tripId: tripId,
      vehicleId: vehicleId,
      driverId: driverId,
    );
  }

  /// Starts continuous GPS streaming during an active trip.
  Future<void> startTracking({
    required String panchayatId,
    String? tripId,
    required String vehicleId,
    required String driverId,
    required void Function(GpsPointModel point) onPoint,
    required void Function(Object error) onError,
  }) async {
    await stopTracking();
    await ensureLocationPermission();

    final settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: _config.gpsDistanceFilterMeters,
    );

    _positionSub = Geolocator.getPositionStream(locationSettings: settings)
        .listen(
      (position) {
        onPoint(
          _fromPosition(
            position,
            panchayatId: panchayatId,
            tripId: tripId,
            vehicleId: vehicleId,
            driverId: driverId,
          ),
        );
      },
      onError: onError,
    );
  }

  Future<void> stopTracking() async {
    await _positionSub?.cancel();
    _positionSub = null;
    resetStoppageTimer();
  }

  void resetStoppageTimer() {
    _stationarySince = null;
    _stoppageAlertTriggeredForEpisode = false;
  }

  /// Evaluates whether the vehicle has been stationary longer than the configured
  /// stoppage threshold while an active trip is underway. Returns true only once
  /// per stationary episode so duplicate alerts are not spammed.
  bool checkUnexpectedStoppage({
    required double speedMps,
    required DateTime timestamp,
    required bool isTripActive,
  }) {
    if (!isTripActive) {
      resetStoppageTimer();
      return false;
    }

    if (speedMps >= _config.stoppageSpeedThresholdMps) {
      resetStoppageTimer();
      return false;
    }

    _stationarySince ??= timestamp;
    final stoppedSeconds = timestamp.difference(_stationarySince!).inSeconds;
    if (!_stoppageAlertTriggeredForEpisode &&
        stoppedSeconds >= _config.stoppageThresholdSeconds) {
      _stoppageAlertTriggeredForEpisode = true;
      return true;
    }
    return false;
  }

  int currentStoppedSeconds(DateTime now) {
    if (_stationarySince == null) return 0;
    return now.difference(_stationarySince!).inSeconds.clamp(0, 86400);
  }

  GpsPointModel _fromPosition(
    Position pos, {
    required String panchayatId,
    String? tripId,
    required String vehicleId,
    required String driverId,
  }) {
    return GpsPointModel(
      panchayatId: panchayatId,
      tripId: tripId,
      vehicleId: vehicleId,
      driverId: driverId,
      latitude: pos.latitude,
      longitude: pos.longitude,
      speedMps: pos.speed.isFinite && pos.speed >= 0 ? pos.speed : 0,
      accuracyMeters: pos.accuracy.isFinite ? pos.accuracy : 0,
      heading: pos.heading.isFinite && pos.heading >= 0 ? pos.heading : 0,
      recordedAt: pos.timestamp,
      isSimulated: false,
    );
  }
}
