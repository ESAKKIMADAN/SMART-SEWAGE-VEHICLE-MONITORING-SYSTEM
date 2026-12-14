import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../models/models.dart';
import 'repository.dart';

/// Single app-wide state holder. Pages read from it and call its methods.
class SuperAdminStore extends ChangeNotifier {
  SuperAdminStore(this.repo);

  final SuperAdminRepository repo;

  List<Panchayat> panchayats = const [];
  List<PanchayatAdminAccount> adminAccounts = const [];
  List<Vehicle> vehicles = const [];
  List<Trip> trips = const [];
  List<AlertItem> alerts = const [];

  bool loading = false;
  String? error;
  DateTime? lastUpdated;

  Timer? _timer;
  void Function()? _stopListening;
  Timer? _debounce;
  bool _disposed = false;

  /// Starts loading data, polling and realtime updates (call after sign-in).
  Future<void> start() async {
    await refresh();
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: AppConfig.refreshSeconds),
      (_) => refresh(silent: true),
    );
    _stopListening?.call();
    _stopListening = repo.listenForChanges(() {
      // Drivers report every few seconds; refresh at most once per 2 seconds.
      _debounce ??= Timer(const Duration(seconds: 2), () {
        _debounce = null;
        refresh(silent: true);
      });
    });
  }

  void stop() {
    _timer?.cancel();
    _debounce?.cancel();
    _debounce = null;
    _stopListening?.call();
    _timer = null;
    _stopListening = null;
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      loading = true;
      error = null;
      notifyListeners();
    }
    try {
      final results = await Future.wait([
        repo.panchayats(),
        repo.vehicles(),
        repo.trips(),
        repo.alerts(),
        repo.panchayatAdmins(),
      ]);
      panchayats = results[0] as List<Panchayat>;
      vehicles = results[1] as List<Vehicle>;
      trips = results[2] as List<Trip>;
      alerts = results[3] as List<AlertItem>;
      adminAccounts = results[4] as List<PanchayatAdminAccount>;
      lastUpdated = DateTime.now();
      error = null;
    } catch (e) {
      // Keep showing the last good data on a silent refresh failure.
      if (!silent || lastUpdated == null) {
        error = 'Could not load data. Please check your connection and try again.';
      }
    }
    loading = false;
    if (!_disposed) notifyListeners();
  }

  /// Runs a write action, then reloads. Returns null on success, else an error message.
  Future<String?> _write(Future<void> Function() action) async {
    try {
      await action();
      await refresh(silent: true);
      return null;
    } catch (e) {
      return 'Could not save. You may not have permission, or the connection failed.';
    }
  }

  Future<String?> createPanchayat(Panchayat p) => _write(() => repo.createPanchayat(p));
  Future<String?> updatePanchayat(Panchayat p) => _write(() => repo.updatePanchayat(p));
  Future<String?> provisionPanchayatAdmin({
    required String panchayatId,
    required String loginId,
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      await repo.provisionPanchayatAdmin(
        panchayatId: panchayatId,
        loginId: loginId,
        email: email,
        password: password,
        fullName: fullName,
      );
      await refresh(silent: true);
      return null;
    } catch (e) {
      return '$e'.replaceFirst('Bad state: ', '').replaceFirst('Invalid argument(s): ', '');
    }
  }

  PanchayatAdminAccount? adminAccountFor(String panchayatId) {
    for (final a in adminAccounts) {
      if (a.panchayatId == panchayatId) return a;
    }
    return null;
  }

  Future<String?> resolveAlert(String id, String remarks) => _write(() => repo.resolveAlert(id, remarks));

  // ---- Lookups & statistics ------------------------------------------------

  String panchayatName(String id) {
    for (final p in panchayats) {
      if (p.id == id) return p.name;
    }
    return id;
  }

  int get activePanchayats => panchayats.where((p) => p.status == PanchayatStatus.active).length;
  int get vehiclesOnTrip => vehicles.where((v) => v.status == VehicleStatus.onTrip).length;
  int get ongoingTrips => trips.where((t) => t.status.isOngoing && t.status != TripStatus.assigned).length;
  int get openAlerts => alerts.where((a) => !a.isResolved).length;
  int get criticalOpenAlerts =>
      alerts.where((a) => !a.isResolved && a.severity == AlertSeverity.critical).length;

  bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  int get tripsToday => trips.where((t) => isSameDay(t.scheduledAt, DateTime.now())).length;
  int get pendingPhotoChecks => trips
      .where((t) => t.status == TripStatus.completed && t.hasPhoto && t.verification == Verification.pending)
      .length;

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
