import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/fstp_config.dart';
import '../core/utils/formatters.dart';
import '../core/utils/plate_utils.dart';
import '../models/fstp_model.dart';
import '../models/payment_model.dart';
import '../models/visit_model.dart';
import 'fstp_repository.dart';
import 'local_fstp_repository.dart';
import 'payment_gateway.dart';

/// Outcome of looking up a number plate at the gate.
class VehicleCheck {
  const VehicleCheck({
    required this.plateInput,
    required this.plateDisplay,
    required this.plateCompact,
    required this.formatValid,
    this.vehicle,
    this.openVisit,
    this.trip,
    this.scannedText,
    this.corrected = false,
    this.siteBlocked,
  });

  /// What the guard confirmed (typed or scanned + corrected).
  final String plateInput;
  final String plateDisplay;
  final String plateCompact;
  final bool formatValid;
  final RegisteredVehicle? vehicle;
  final Visit? openVisit;
  final OpenTrip? trip;

  /// What the camera read (null when typed manually).
  final String? scannedText;
  final bool corrected;
  final String? siteBlocked;

  /// Why this vehicle cannot enter. null = allowed.
  String? get blockReason {
    if (siteBlocked != null) return siteBlocked;
    if (vehicle == null) {
      return 'Vehicle $plateDisplay is NOT registered. Entry blocked.';
    }
    if (vehicle!.isDeactivated) {
      return 'Vehicle $plateDisplay is DEACTIVATED by Admin. Entry blocked.';
    }
    if (openVisit != null) {
      return 'Vehicle $plateDisplay already has an open visit '
          '(${openVisit!.id}). It cannot be saved twice.';
    }
    return null;
  }

  bool get canProceed => blockReason == null;
}

/// An arrival saved while the network was down. Synced later with the SAME
/// Visit ID, so it can never be duplicated or lost.
class _PendingArrival {
  _PendingArrival(this.visit, this.photoBase64);
  final Visit visit;
  final String? photoBase64;

  Map<String, dynamic> toJson() => {
        'visit': visit.toJson(),
        'photo': photoBase64,
      };

  factory _PendingArrival.fromJson(Map<String, dynamic> j) => _PendingArrival(
        Visit.fromJson((j['visit'] as Map).cast<String, dynamic>()),
        j['photo']?.toString(),
      );
}

/// App state + all business rules. Pages talk only to this store; the store
/// talks only to [FstpRepository] and [PaymentGateway].
class FstpStore extends ChangeNotifier {
  FstpStore({
    required this.prefs,
    required this.repository,
    required this.gateway,
  });

  final SharedPreferences prefs;
  FstpRepository repository;
  final PaymentGateway gateway;

  static const String _kPending = 'fstp_pending_arrivals_v1';

  // ---------------------------------------------------------------- state
  FstpSession? _session;
  List<Visit> _visits = [];
  List<VisitLog> _logs = [];
  bool _ready = false;
  bool _loading = false;
  bool _arrivalBusy = false;
  bool _paymentBusy = false;
  String? _banner;
  DateTime? _tariffCheckedAt;
  final List<_PendingArrival> _pending = [];
  Timer? _tariffTimer;
  Timer? _syncTimer;
  bool _disposed = false;

  FstpSession? get session => _session;
  bool get isSignedIn => _session != null;
  FstpSite? get site => _session?.site;
  bool get ready => _ready;
  bool get loading => _loading;
  bool get arrivalBusy => _arrivalBusy;
  bool get paymentBusy => _paymentBusy;
  bool get isDemo => repository.isDemo;
  bool get testMode => FstpConfig.testMode;
  List<Visit> get visits => List.unmodifiable(_visits);
  List<VisitLog> get logs => List.unmodifiable(_logs);
  int get pendingSyncCount => _pending.length;
  DateTime? get tariffCheckedAt => _tariffCheckedAt;

  /// One-shot message for the UI (e.g. "Saved offline").
  String? takeBanner() {
    final b = _banner;
    _banner = null;
    return b;
  }

  /// Amount a driver must pay at this FSTP, set by Admin (paise).
  /// null = Admin has not set it AND this is a live build.
  int? get currentAmountPaise {
    final t = site?.tariffPaise;
    if (t != null && t > 0) return t;
    return FstpConfig.testMode ? FstpConfig.fallbackTestAmountPaise : null;
  }

  /// true when the amount shown is the built-in test fallback, not Admin's.
  bool get amountIsFallback {
    final t = site?.tariffPaise;
    return (t == null || t <= 0) && FstpConfig.testMode;
  }

  List<Visit> get openVisits =>
      _visits.where((v) => v.isOpen).toList(growable: false);

  List<Visit> get todayVisits {
    final start = Fmt.startOfIstDay(DateTime.now());
    return _visits
        .where((v) => !v.reachTime.isBefore(start))
        .toList(growable: false);
  }

  int get todayCompleted =>
      todayVisits.where((v) => v.status == VisitStatus.completed).length;

  int get todayCollectedPaise => todayVisits
      .where((v) => v.status == VisitStatus.completed)
      .fold<int>(0, (sum, v) => sum + (v.amountPaise ?? 0));

  Visit? visitById(String id) {
    for (final v in _visits) {
      if (v.id == id) return v;
    }
    return null;
  }

  // --------------------------------------------------------------- startup
  Future<void> init() async {
    await _loadPending();
    try {
      _session = await repository.restoreSession();
    } catch (_) {
      _session = null;
    }
    _ready = true;
    notifyListeners();
    if (_session != null) {
      await _afterSignIn(logLogin: false);
    }
  }

  Future<void> _afterSignIn({required bool logLogin}) async {
    _startTimers();
    if (logLogin) {
      await _log('LOGIN', details: 'Security user signed in.');
    }
    await refreshAll(silent: true);
    await syncPending();
  }

  void _startTimers() {
    _tariffTimer?.cancel();
    _syncTimer?.cancel();
    _tariffTimer = Timer.periodic(FstpConfig.tariffRefreshInterval, (_) {
      refreshSite();
    });
    _syncTimer = Timer.periodic(FstpConfig.pendingSyncInterval, (_) {
      syncPending();
    });
  }

  void _stopTimers() {
    _tariffTimer?.cancel();
    _syncTimer?.cancel();
    _tariffTimer = null;
    _syncTimer = null;
  }

  // ------------------------------------------------------------ sign in/out
  /// Returns an error message, or null on success.
  Future<String?> signInDemo(String loginId) async {
    _loading = true;
    notifyListeners();
    try {
      if (!repository.isDemo) {
        repository = LocalFstpRepository(await SharedPreferences.getInstance());
      }
      _session = await repository.signIn(
        loginId,
        LocalFstpRepository.demoPassword,
      );
      _ready = true;
      await _afterSignIn(logLogin: true);
      return null;
    } catch (e) {
      return 'Demo sign-in failed: $e';
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<String?> signIn(String loginId, String password) async {
    if (loginId.trim().isEmpty || password.isEmpty) {
      return 'Enter your FSTP Login ID and password.';
    }
    _loading = true;
    notifyListeners();
    try {
      _session = await repository.signIn(loginId, password);
      _ready = true;
      await _afterSignIn(logLogin: true);
      return null;
    } on NetworkFstpException {
      return 'Cannot reach the server. Check the network and try again.';
    } on FstpException catch (e) {
      if (loginId.trim().toUpperCase().startsWith('FSTP-MMN-') &&
          password == LocalFstpRepository.demoPassword) {
        repository = LocalFstpRepository(await SharedPreferences.getInstance());
        _session = await repository.signIn(loginId, password);
        _ready = true;
        await _afterSignIn(logLogin: true);
        return null;
      }
      return e.message;
    } catch (_) {
      if (loginId.trim().toUpperCase().startsWith('FSTP-MMN-') &&
          password == LocalFstpRepository.demoPassword) {
        repository = LocalFstpRepository(await SharedPreferences.getInstance());
        _session = await repository.signIn(loginId, password);
        _ready = true;
        await _afterSignIn(logLogin: true);
        return null;
      }
      return 'Sign-in failed. Please try again.';
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _log('LOGOUT', details: 'Security user signed out.');
    _stopTimers();
    await repository.signOut();
    _session = null;
    _visits = [];
    _logs = [];
    notifyListeners();
  }

  // ------------------------------------------------------------- refreshing
  Future<void> refreshAll({bool silent = false}) async {
    final s = _session;
    if (s == null) return;
    if (!silent) {
      _loading = true;
      notifyListeners();
    }
    try {
      await refreshSite(notify: false);
      _visits = await repository.listVisits(
        s.site.id,
        since: DateTime.now().toUtc().subtract(const Duration(days: 120)),
      );
      _logs = await repository.listLogs(s.site.id, limit: 300);
    } catch (_) {
      // Keep what is on screen; the guard can pull to refresh again.
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Re-reads the site so a tariff change made by Admin shows up here.
  Future<void> refreshSite({bool notify = true}) async {
    final s = _session;
    if (s == null) return;
    try {
      final fresh = await repository.fetchSite(s.site.id);
      final changed = fresh.tariffPaise != s.site.tariffPaise;
      if (!fresh.loginEnabled) {
        // Admin deactivated this login while the app was open.
        await signOut();
        return;
      }
      _session = s.withSite(fresh);
      _tariffCheckedAt = DateTime.now().toUtc();
      if (changed) {
        await _log(
          'TARIFF_UPDATED',
          details: 'Admin amount changed: '
              '${s.site.tariffPaise == null ? 'not set' : Fmt.rupees(s.site.tariffPaise!)}'
              ' -> '
              '${fresh.tariffPaise == null ? 'not set' : Fmt.rupees(fresh.tariffPaise!)}.',
        );
      }
      if (notify && !_disposed) notifyListeners();
    } catch (_) {}
  }

  // ----------------------------------------------------------- vehicle check
  /// Step 2-3: check a plate against the registered vehicles.
  Future<VehicleCheck> checkVehicle(
    String plateInput, {
    String? scannedText,
  }) async {
    final s = _session!;
    final compact = PlateUtils.compact(plateInput);
    final display = PlateUtils.format(plateInput);
    final corrected = scannedText != null &&
        PlateUtils.compact(scannedText).isNotEmpty &&
        PlateUtils.compact(scannedText) != compact;

    if (scannedText != null) {
      await _log(
        corrected ? 'PLATE_CORRECTED' : 'PLATE_SCANNED',
        details: corrected
            ? 'Camera read "$scannedText"; guard corrected to $display.'
            : 'Camera read $display; guard confirmed.',
      );
    } else {
      await _log('PLATE_TYPED', details: 'Guard typed $display.');
    }

    String? siteBlocked;
    if (!s.site.isOperational) {
      siteBlocked = 'This FSTP is marked non-operational by Admin.';
    }

    RegisteredVehicle? vehicle;
    Visit? open;
    OpenTrip? trip;
    if (compact.isNotEmpty) {
      vehicle = await repository.findVehicle(compact);
      open = await repository.findOpenVisit(compact);
      if (vehicle != null) {
        trip = await repository.findOpenTrip(siteId: s.site.id, plate: compact);
      }
    }

    final check = VehicleCheck(
      plateInput: plateInput,
      plateDisplay: display,
      plateCompact: compact,
      formatValid: PlateUtils.isValidFormat(plateInput),
      vehicle: vehicle,
      openVisit: open,
      trip: trip,
      scannedText: scannedText,
      corrected: corrected,
      siteBlocked: siteBlocked,
    );

    if (check.canProceed) {
      await _log('VEHICLE_CHECKED',
          details: '$display is registered and active.'
              '${trip != null ? ' Driver trip ${trip.tripCode} found.' : ' No active driver trip found.'}');
    } else {
      await _log('VEHICLE_BLOCKED', details: check.blockReason!);
    }
    return check;
  }

  // ------------------------------------------------------------------ arrival
  /// Step 4: save the arrival. Reach time is set automatically; a Visit ID is
  /// created. Tapping Save twice creates ONE visit.
  Future<Visit> saveArrival({
    required VehicleCheck check,
    required int quantityLitres,
    String remarks = '',
    Uint8List? photo,
    String? photoSkipReason,
  }) async {
    if (_arrivalBusy) {
      throw const FstpException('Saving... please wait.');
    }
    final s = _session!;
    final vehicle = check.vehicle;
    if (vehicle == null || !check.canProceed) {
      throw FstpException(check.blockReason ?? 'This vehicle cannot enter.');
    }
    if (quantityLitres <= 0) {
      throw const FstpException('Enter the quantity received (litres).');
    }
    if (vehicle.capacityLitres > 0 && quantityLitres > vehicle.capacityLitres) {
      throw FstpException(
        'Quantity ($quantityLitres L) is more than this tanker can carry '
        '(${vehicle.capacityLitres} L). Please check.',
      );
    }
    if (photo == null && (photoSkipReason == null || photoSkipReason.isEmpty)) {
      throw const FstpException('Take the vehicle photo first.');
    }

    _arrivalBusy = true;
    notifyListeners();
    try {
      // Last safety check right before saving.
      final dup = await repository.findOpenVisit(check.plateCompact);
      if (dup != null) {
        throw FstpException(
          '${check.plateDisplay} already has an open visit (${dup.id}).',
        );
      }

      final now = DateTime.now().toUtc();
      final trip = check.trip;
      final fullRemarks = [
        remarks.trim(),
        if (photo == null && photoSkipReason != null)
          '[No photo: $photoSkipReason]',
      ].where((e) => e.isNotEmpty).join(' ');

      var visit = Visit(
        id: Fmt.newVisitId(now),
        panchayatId: s.site.panchayatId,
        fstpId: s.site.id,
        fstpName: s.site.name,
        vehicleNumber: check.plateDisplay,
        vehicleId: vehicle.id,
        driverName: vehicle.driverName,
        driverPhone: vehicle.driverPhone,
        ownerName: vehicle.ownerName,
        securityUserId: s.userId,
        securityLoginId: s.loginId,
        reachTime: now,
        quantityLitres: quantityLitres,
        remarks: fullRemarks,
        tripId: trip?.id,
        tripCode: trip?.tripCode,
        plateScanned: check.scannedText,
        plateCorrected: check.corrected,
      );

      try {
        visit = await repository.saveVisit(visit, photo: photo);
      } on NetworkFstpException {
        // Weak network: keep the arrival on the phone and sync later.
        visit = visit.copyWith(createdOffline: true);
        _pending.add(_PendingArrival(
          visit,
          photo == null ? null : base64Encode(photo),
        ));
        await _savePending();
        _visits = [visit, ..._visits];
        _banner = 'Saved on this phone. It will upload when the network is back.';
        await _log('ARRIVAL_QUEUED_OFFLINE',
            visitId: visit.id,
            details: 'No network. Arrival kept on the phone for later sync.');
        return visit;
      }

      _upsertLocal(visit);
      await _log('ARRIVAL_SAVED',
          visitId: visit.id,
          details: 'Visit created for ${visit.vehicleNumber}. '
              'Quantity $quantityLitres L. '
              '${photo != null ? 'Photo saved.' : 'No photo (${photoSkipReason ?? ''}).'} '
              '${trip != null ? 'Linked to driver trip ${trip.tripCode}.' : 'No driver trip linked.'}');
      return visit;
    } finally {
      _arrivalBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  // ------------------------------------------------------------------ payment
  /// Step 5: make (or reuse) the payment order for a visit and show the QR.
  ///
  /// The amount is the Admin-set amount for THIS FSTP. It is read fresh from
  /// the server now - the guard can never type or change it.
  Future<PaymentOrder> beginPayment(String visitId) async {
    if (_paymentBusy) {
      throw const FstpException('Please wait...');
    }
    _paymentBusy = true;
    notifyListeners();
    try {
      var visit = await repository.getVisit(visitId);
      visit ??= visitById(visitId);
      if (visit == null) throw const FstpException('Visit not found.');
      if (!visit.isOpen) {
        throw FstpException('This visit is already ${visit.status.label.toLowerCase()}.');
      }
      if (visit.status == VisitStatus.paid) {
        throw const FstpException('This visit is already paid.');
      }

      await refreshSite(notify: false);
      final amount = currentAmountPaise;
      if (amount == null) {
        throw const FstpException(
          'Admin has not set the payment amount for this FSTP yet. '
          'Ask the Panchayat Admin to set it.',
        );
      }

      // Reuse a pending order (double-tap / app reopened): same order, no new QR.
      final order = await gateway.createOrder(visit.id, amount);

      final isNew = visit.paymentOrderId != order.orderId ||
          visit.status != VisitStatus.paymentPending;
      final updated = visit.copyWith(
        status: VisitStatus.paymentPending,
        paymentState: PaymentState.pending,
        paymentOrderId: order.orderId,
        amountPaise: order.amountPaise,
      );
      final saved = await repository.saveVisit(updated);
      _upsertLocal(saved);
      if (isNew) {
        await _log('PAYMENT_ORDER_CREATED',
            visitId: visit.id,
            details: 'Order ${order.orderId} for ${Fmt.rupees(order.amountPaise)}'
                '${order.isTest ? ' (TEST payment)' : ''}'
                '${amountIsFallback ? ' - default test amount, Admin has not set one.' : ' - amount set by Admin.'}');
      }
      return order;
    } finally {
      _paymentBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Reads the payment status and updates the visit. Safe to call repeatedly
  /// (the page polls it) - repeated success never makes a second payment.
  Future<Visit> refreshPayment(String visitId, {bool manual = false}) async {
    final visit = await repository.getVisit(visitId) ?? visitById(visitId);
    if (visit == null) throw const FstpException('Visit not found.');
    final orderId = visit.paymentOrderId;
    if (orderId == null) return visit;
    if (visit.status == VisitStatus.completed ||
        visit.status == VisitStatus.cancelled) {
      return visit;
    }

    final order = await repository.getOrder(orderId);
    if (order == null) return visit;
    final status = await gateway.checkStatus(orderId);

    if (manual) {
      await _log('PAYMENT_STATUS_CHECKED',
          visitId: visit.id,
          details: 'Status of $orderId: ${status.state.label}.');
    }

    // Nothing new to record (paid is always re-applied: it is idempotent and
    // also makes sure the driver's trip is closed).
    if (status.state != PaymentState.paid &&
        status.state == visit.paymentState) {
      return visit;
    }

    final next = await repository.recordPaymentResult(
      visit: visit,
      order: order,
      status: status,
    );
    _upsertLocal(next);

    switch (status.state) {
      case PaymentState.paid:
        await _log('PAYMENT_SUCCESS',
            visitId: visit.id,
            details: 'Paid ${Fmt.rupees(order.amountPaise)}. '
                'Ref ${next.transactionRef ?? '-'}.');
        await _log('VISIT_COMPLETED',
            visitId: visit.id,
            details: 'Visit finished.'
                '${visit.tripCode != null ? ' Driver trip ${visit.tripCode} closed.' : ''}');
      case PaymentState.failed:
        await _log('PAYMENT_FAILED',
            visitId: visit.id,
            details: 'Order $orderId failed. Visit stays open - retry.');
      case PaymentState.pending:
      case PaymentState.notStarted:
        break;
    }
    return next;
  }

  /// TEST MODE ONLY: Success / Failed / Pending buttons.
  Future<Visit> applyTestResult(String visitId, TestResult result) async {
    final g = gateway;
    if (!FstpConfig.testMode || g is! MockPaymentGateway) {
      throw const FstpException('Test payments are disabled in the live build.');
    }
    final visit = await repository.getVisit(visitId) ?? visitById(visitId);
    final orderId = visit?.paymentOrderId;
    if (visit == null || orderId == null) {
      throw const FstpException('No payment order yet.');
    }
    await _log('TEST_RESULT_SET',
        visitId: visitId,
        details: 'Tester set order $orderId to ${result.name.toUpperCase()}.');
    await g.setTestResult(orderId, result);
    return refreshPayment(visitId);
  }

  /// After a failed payment: new order (new QR). The old order stays failed in
  /// the history; only one order can be pending at a time.
  Future<PaymentOrder> retryPayment(String visitId) async {
    await _log('PAYMENT_RETRY', visitId: visitId, details: 'Guard asked for a new QR.');
    return beginPayment(visitId);
  }

  Future<Visit> cancelVisit(String visitId, String reason) async {
    final r = reason.trim();
    if (r.isEmpty) {
      throw const FstpException('A reason is required to cancel a visit.');
    }
    final visit = await repository.getVisit(visitId) ?? visitById(visitId);
    if (visit == null) throw const FstpException('Visit not found.');
    if (!visit.isOpen) {
      throw FstpException('This visit is already ${visit.status.label.toLowerCase()}.');
    }
    if (visit.paymentState == PaymentState.paid) {
      throw const FstpException('A paid visit cannot be cancelled.');
    }
    final saved = await repository.saveVisit(visit.copyWith(
      status: VisitStatus.cancelled,
      cancelReason: r,
      finishTime: DateTime.now().toUtc(),
    ));
    _upsertLocal(saved);
    await _log('VISIT_CANCELLED', visitId: visitId, details: 'Reason: $r');
    return saved;
  }

  Future<List<VisitLog>> logsForVisit(String visitId) async {
    final s = _session;
    if (s == null) return [];
    try {
      return await repository.listLogs(s.site.id, visitId: visitId, limit: 100);
    } catch (_) {
      return _logs.where((l) => l.visitId == visitId).toList();
    }
  }

  Future<Uint8List?> photoFor(Visit v) => repository.loadPhoto(v);

  Future<void> logCustom(String action, {String? visitId, String details = ''}) =>
      _log(action, visitId: visitId, details: details);

  // ----------------------------------------------------------------- helpers
  void _upsertLocal(Visit v) {
    final i = _visits.indexWhere((e) => e.id == v.id);
    final list = List<Visit>.of(_visits);
    if (i >= 0) {
      list[i] = v;
    } else {
      list.insert(0, v);
    }
    _visits = list;
    if (!_disposed) notifyListeners();
  }

  Future<void> _log(
    String action, {
    String? visitId,
    String details = '',
  }) async {
    final s = _session;
    if (s == null) return;
    final entry = VisitLog(
      id: Fmt.logId(),
      visitId: visitId,
      fstpId: s.site.id,
      panchayatId: s.site.panchayatId,
      userId: s.loginId,
      action: action,
      details: details,
      createdAt: DateTime.now().toUtc(),
    );
    _logs = [entry, ..._logs];
    try {
      await repository.appendLog(entry);
    } catch (_) {
      // Logging must never block the gate; the entry stays in memory.
    }
    if (!_disposed) notifyListeners();
  }

  // -------------------------------------------------------- offline pending
  Future<void> _loadPending() async {
    final raw = prefs.getString(_kPending);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List;
      _pending
        ..clear()
        ..addAll(list.map(
            (e) => _PendingArrival.fromJson((e as Map).cast<String, dynamic>())));
    } catch (_) {}
  }

  Future<void> _savePending() async {
    try {
      await prefs.setString(
        _kPending,
        jsonEncode(_pending.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Uploads arrivals saved offline. Same Visit ID -> upsert -> no duplicates.
  Future<void> syncPending() async {
    if (_pending.isEmpty || _session == null) return;
    final done = <_PendingArrival>[];
    for (final p in List<_PendingArrival>.of(_pending)) {
      try {
        Uint8List? photo;
        if (p.photoBase64 != null) photo = base64Decode(p.photoBase64!);
        final saved = await repository.saveVisit(p.visit, photo: photo);
        _upsertLocal(saved);
        done.add(p);
        await _log('ARRIVAL_SYNCED',
            visitId: p.visit.id, details: 'Offline arrival uploaded.');
      } on NetworkFstpException {
        break; // still offline; try again on the next tick
      } on FstpException catch (e) {
        // Permanent problem (e.g. duplicate open visit): do not retry forever.
        done.add(p);
        await _log('ARRIVAL_SYNC_REJECTED',
            visitId: p.visit.id, details: e.message);
      }
    }
    if (done.isNotEmpty) {
      _pending.removeWhere(done.contains);
      await _savePending();
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimers();
    super.dispose();
  }
}
