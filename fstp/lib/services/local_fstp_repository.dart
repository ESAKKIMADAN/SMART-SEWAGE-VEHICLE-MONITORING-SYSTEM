import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/plate_utils.dart';
import '../models/fstp_model.dart';
import '../models/payment_model.dart';
import '../models/visit_model.dart';
import 'fstp_repository.dart';

/// DEMO MODE backend.
///
/// Used when no Supabase credentials are supplied. Everything here is clearly
/// labelled TEST data (never real government data). It behaves like the shared
/// backend - FSTP login, Admin-set tariff, registered vehicles, driver trips,
/// payment ledger, immutable logs - and keeps its data in the browser so a
/// refresh / app restart continues the same visit.
class LocalFstpRepository implements FstpRepository {
  LocalFstpRepository(this._prefs) {
    _load();
  }

  static const String demoPassword = 'Test@1234';
  static const String _kState = 'fstp_demo_state_v1';
  static const String _kPhotos = 'fstp_demo_photos_v1';
  static const String _kSession = 'fstp_demo_session_v1';
  static const int _maxPhotos = 5;

  final SharedPreferences _prefs;

  late List<FstpSite> _sites;
  late List<RegisteredVehicle> _vehicles;
  late List<OpenTrip> _trips;
  final Map<String, Visit> _visits = {};
  final Map<String, PaymentOrder> _orders = {};
  final List<VisitLog> _logs = [];
  final Map<String, String> _photos = {}; // visitId -> base64, oldest first

  @override
  bool get isDemo => true;

  // -------------------------------------------------------------- seed data
  static const String _panchayat = 'panchayat-tn-001';

  static List<FstpSite> _seedSites() => List.of(const [
        FstpSite(
          id: 'disp-001',
          panchayatId: _panchayat,
          name: 'Sample FSTP - Maraimalai Nagar Central',
          address: 'Illustrative test site, Maraimalai Nagar',
          latitude: 12.8000,
          longitude: 80.0230,
          securityName: 'Test Security Contact',
          securityPhone: '9876543210',
          loginId: 'FSTP-MMN-001',
          tariffPaise: 30000,
        ),
        FstpSite(
          id: 'disp-002',
          panchayatId: _panchayat,
          name: 'Sample FSTP - Kattankulathur Road',
          address: 'Illustrative test site, Chengalpattu',
          latitude: 12.8080,
          longitude: 80.0360,
          securityName: 'Test Security Contact',
          securityPhone: '9876543211',
          loginId: 'FSTP-MMN-002',
          tariffPaise: 20000,
        ),
        FstpSite(
          id: 'disp-003',
          panchayatId: _panchayat,
          name: 'Sample FSTP - Potheri Approach',
          address: 'Illustrative test site, Chengalpattu',
          latitude: 12.7850,
          longitude: 80.0350,
          securityName: 'Test Security Contact',
          securityPhone: '9876543212',
          loginId: 'FSTP-MMN-003',
          tariffPaise: 25000,
        ),
        FstpSite(
          id: 'disp-004',
          panchayatId: _panchayat,
          name: 'Sample FSTP - Guduvancheri Approach',
          address: 'Illustrative test site, Chengalpattu',
          latitude: 12.7910,
          longitude: 80.0120,
          securityName: 'Test Security Contact',
          securityPhone: '9876543213',
          loginId: 'FSTP-MMN-004',
          tariffPaise: 30000,
        ),
        FstpSite(
          id: 'disp-005',
          panchayatId: _panchayat,
          name: 'Sample FSTP - Singaperumal Koil Road (inactive)',
          address: 'Illustrative test site, Chengalpattu',
          latitude: 12.8140,
          longitude: 80.0180,
          securityName: 'Test Security Contact',
          securityPhone: '9876543214',
          loginId: 'FSTP-MMN-005',
          isOperational: false,
          loginEnabled: false,
        ),
      ]);

  static const List<String> _drivers = [
    'Karthik Raja', 'Senthil Nathan', 'Muthu Kumar', 'Vigneshwaran S',
    'Prakash Raj', 'Ramesh Babu', 'Arjun Pandian', 'Dinesh Vel',
    'Saravanan M', 'Suresh Kannan', 'Balaji K', 'Manikandan P',
    'Ganesan R', 'Selvamani T', 'Thangapandi V', 'Jeyakumar N',
    'Anandhan S', 'Kannan M',
  ];

  static const List<String> _owners = [
    'Chengalpattu Vacuum Tankers (Sample)', 'Bharath Civic Solutions',
    'Velavan Waste Logistics', 'Kaveri Sanitation & Co',
    'Pandian Eco Tankers', 'Aravind Civic Fleet',
  ];

  static List<RegisteredVehicle> _seedVehicles() {
    const capacities = [6000, 8000, 10000];
    return List.generate(_drivers.length, (i) {
      var status = i < 6 ? 'onTrip' : 'available';
      var loginEnabled = true;
      if (i == 15) status = 'maintenance'; // TN-19-SV-1016
      if (i == 16) status = 'inactive'; // TN-19-SV-1017 deactivated
      if (i == 17) loginEnabled = false; // TN-19-SV-1018 login disabled
      return RegisteredVehicle(
        id: 'veh-${(i + 1).toString().padLeft(3, '0')}',
        panchayatId: _panchayat,
        registrationNumber: 'TN-19-SV-${1001 + i}',
        vehicleType: 'Vacuum Suction Tanker',
        capacityLitres: capacities[i % capacities.length],
        ownerName: _owners[i % _owners.length],
        ownerPhone: '984201${1000 + i % _owners.length}',
        driverName: _drivers[i],
        driverPhone: '978902${1000 + i}',
        status: status,
        loginEnabled: loginEnabled,
      );
    });
  }

  static List<OpenTrip> _seedTrips() => List.of(const [
        OpenTrip(
          id: 'trip-d1001',
          tripCode: 'TRP-DEMO-1001',
          vehicleNumber: 'TN-19-SV-1001',
          status: 'inTransit',
          disposalLocationId: 'disp-001',
          driverName: 'Karthik Raja',
        ),
        OpenTrip(
          id: 'trip-d1002',
          tripCode: 'TRP-DEMO-1002',
          vehicleNumber: 'TN-19-SV-1002',
          status: 'disposalPending',
          disposalLocationId: 'disp-001',
          driverName: 'Senthil Nathan',
        ),
        OpenTrip(
          id: 'trip-d1003',
          tripCode: 'TRP-DEMO-1003',
          vehicleNumber: 'TN-19-SV-1003',
          status: 'inTransit',
          disposalLocationId: 'disp-001',
          driverName: 'Muthu Kumar',
        ),
        OpenTrip(
          id: 'trip-d1004',
          tripCode: 'TRP-DEMO-1004',
          vehicleNumber: 'TN-19-SV-1004',
          status: 'inTransit',
          disposalLocationId: 'disp-002',
          driverName: 'Vigneshwaran S',
        ),
        OpenTrip(
          id: 'trip-d1005',
          tripCode: 'TRP-DEMO-1005',
          vehicleNumber: 'TN-19-SV-1005',
          status: 'disposalPending',
          disposalLocationId: 'disp-001',
          driverName: 'Prakash Raj',
        ),
      ]);

  // ------------------------------------------------------------ persistence
  void _load() {
    _sites = _seedSites();
    _vehicles = _seedVehicles();
    _trips = _seedTrips();

    final raw = _prefs.getString(_kState);
    if (raw != null && raw.isNotEmpty) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;

        final tariffs = (m['tariffs'] as Map?)?.cast<String, dynamic>() ?? {};
        _sites = _sites.map((s) {
          final t = tariffs[s.id];
          if (t is Map) {
            final map = t.cast<String, dynamic>();
            final p = (map['paise'] as num?)?.toInt();
            return FstpSite(
              id: s.id,
              panchayatId: s.panchayatId,
              name: s.name,
              address: s.address,
              latitude: s.latitude,
              longitude: s.longitude,
              securityName: s.securityName,
              securityPhone: s.securityPhone,
              loginId: s.loginId,
              tariffPaise: p,
              tariffUpdatedAt: map['at'] == null
                  ? null
                  : DateTime.parse(map['at'].toString()).toUtc(),
              isOperational: s.isOperational,
              loginEnabled: s.loginEnabled,
            );
          }
          return s;
        }).toList();

        final tripStatus =
            (m['trip_status'] as Map?)?.cast<String, dynamic>() ?? {};
        _trips = _trips
            .map((t) => tripStatus.containsKey(t.id)
                ? t.copyWith(status: tripStatus[t.id].toString())
                : t)
            .toList();

        for (final v in (m['visits'] as List? ?? const [])) {
          final visit = Visit.fromJson((v as Map).cast<String, dynamic>());
          _visits[visit.id] = visit;
        }
        for (final o in (m['orders'] as List? ?? const [])) {
          final order = PaymentOrder.fromJson((o as Map).cast<String, dynamic>());
          _orders[order.orderId] = order;
        }
        for (final l in (m['logs'] as List? ?? const [])) {
          _logs.add(VisitLog.fromJson((l as Map).cast<String, dynamic>()));
        }
      } catch (_) {
        // Corrupt demo state: start fresh rather than crash the demo.
        _visits.clear();
        _orders.clear();
        _logs.clear();
      }
    }

    final photos = _prefs.getString(_kPhotos);
    if (photos != null && photos.isNotEmpty) {
      try {
        final m = (jsonDecode(photos) as Map).cast<String, dynamic>();
        for (final e in m.entries) {
          _photos[e.key] = e.value.toString();
        }
      } catch (_) {}
    }
  }

  Future<void> _save() async {
    final tariffs = <String, dynamic>{
      for (final s in _sites)
        s.id: {
          'paise': s.tariffPaise,
          'at': s.tariffUpdatedAt?.toIso8601String(),
        },
    };
    final state = <String, dynamic>{
      'tariffs': tariffs,
      'trip_status': {for (final t in _trips) t.id: t.status},
      'visits': _visits.values.map((v) => v.toJson()).toList(),
      'orders': _orders.values.map((o) => o.toJson()).toList(),
      'logs': _logs.map((l) => l.toJson()).toList(),
    };
    try {
      await _prefs.setString(_kState, jsonEncode(state));
    } catch (_) {}
  }

  Future<void> _savePhotos() async {
    try {
      await _prefs.setString(_kPhotos, jsonEncode(_photos));
    } catch (_) {}
  }

  // ---------------------------------------------------------------- session
  FstpSite _siteByLogin(String loginId) => _sites.firstWhere(
        (s) => s.loginId.toUpperCase() == loginId.trim().toUpperCase(),
        orElse: () => throw const FstpException(
          'Login ID or password is incorrect.',
        ),
      );

  FstpSession _sessionFor(FstpSite site) => FstpSession(
        site: site,
        userId: 'demo-user-${site.id}',
        loginId: site.loginId,
        displayName: site.securityName,
      );

  @override
  Future<FstpSession?> restoreSession() async {
    final loginId = _prefs.getString(_kSession);
    if (loginId == null || loginId.isEmpty) return null;
    try {
      final site = _siteByLogin(loginId);
      if (!site.loginEnabled) return null;
      return _sessionFor(site);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<FstpSession> signIn(String loginId, String password) async {
    final site = _siteByLogin(loginId);
    if (password != demoPassword) {
      throw const FstpException('Login ID or password is incorrect.');
    }
    if (!site.loginEnabled) {
      throw const FstpException(
        'This FSTP login is deactivated by Admin. Contact the Panchayat office.',
      );
    }
    await _prefs.setString(_kSession, site.loginId);
    return _sessionFor(site);
  }

  @override
  Future<void> signOut() async {
    await _prefs.remove(_kSession);
  }

  @override
  Future<FstpSite> fetchSite(String siteId) async =>
      _sites.firstWhere((s) => s.id == siteId);

  // ---------------------------------------------------------------- lookups
  @override
  Future<RegisteredVehicle?> findVehicle(String plate) async {
    final p = PlateUtils.compact(plate);
    for (final v in _vehicles) {
      if (PlateUtils.compact(v.registrationNumber) == p) return v;
    }
    return null;
  }

  @override
  Future<OpenTrip?> findOpenTrip({
    required String siteId,
    required String plate,
  }) async {
    final p = PlateUtils.compact(plate);
    for (final t in _trips) {
      if (!t.isClosed &&
          t.disposalLocationId == siteId &&
          PlateUtils.compact(t.vehicleNumber) == p) {
        return t;
      }
    }
    return null;
  }

  @override
  Future<Visit?> findOpenVisit(String plate) async {
    final p = PlateUtils.compact(plate);
    for (final v in _visits.values) {
      if (v.isOpen && PlateUtils.compact(v.vehicleNumber) == p) return v;
    }
    return null;
  }

  // ----------------------------------------------------------------- visits
  @override
  Future<Visit> saveVisit(Visit visit, {Uint8List? photo}) async {
    // One open visit per vehicle (database has the same partial unique index).
    final existing = await findOpenVisit(visit.vehicleNumber);
    if (existing != null && existing.id != visit.id && visit.isOpen) {
      throw FstpException(
        '${visit.vehicleNumber} already has an open visit (${existing.id}).',
      );
    }

    var saved = visit;
    if (photo != null && photo.isNotEmpty) {
      _photos.remove(visit.id);
      _photos[visit.id] = base64Encode(photo);
      while (_photos.length > _maxPhotos) {
        _photos.remove(_photos.keys.first);
      }
      await _savePhotos();
      saved = saved.copyWith(photoPath: 'local:${visit.id}');
    }
    _visits[saved.id] = saved;
    await _save();
    return saved;
  }

  @override
  Future<Visit?> getVisit(String id) async => _visits[id];

  @override
  Future<List<Visit>> listVisits(
    String siteId, {
    DateTime? since,
    int limit = 300,
  }) async {
    final list = _visits.values
        .where((v) =>
            v.fstpId == siteId &&
            (since == null || !v.reachTime.isBefore(since)))
        .toList()
      ..sort((a, b) => b.reachTime.compareTo(a.reachTime));
    return list.take(limit).toList();
  }

  @override
  Future<Uint8List?> loadPhoto(Visit visit) async {
    final b64 = _photos[visit.id];
    if (b64 == null) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  // --------------------------------------------------------------- payments
  @override
  Future<List<PaymentOrder>> listOrdersForVisit(String visitId) async {
    final list = _orders.values.where((o) => o.visitId == visitId).toList()
      ..sort((a, b) => a.attempt.compareTo(b.attempt));
    return list;
  }

  @override
  Future<PaymentOrder?> getOrder(String orderId) async => _orders[orderId];

  @override
  Future<PaymentOrder> saveOrder(PaymentOrder order) async {
    _orders[order.orderId] = order; // upsert on order id: idempotent
    await _save();
    return order;
  }

  @override
  Future<Visit> recordPaymentResult({
    required Visit visit,
    required PaymentOrder order,
    required PaymentStatus status,
  }) async {
    final current = _visits[visit.id] ?? visit;

    // Idempotent: never pay or close twice.
    if (current.status == VisitStatus.completed &&
        current.paymentState == PaymentState.paid) {
      return current;
    }
    if (current.status == VisitStatus.cancelled) return current;

    final stored = _orders[order.orderId] ?? order;
    final now = DateTime.now().toUtc();
    Visit next;

    if (status.state == PaymentState.paid) {
      final txn = status.transactionRef ?? stored.transactionRef;
      final paidAt = status.paidAt ?? stored.paidAt ?? now;
      _orders[order.orderId] = stored.copyWith(
        state: PaymentState.paid,
        transactionRef: txn,
        paidAt: paidAt,
      );
      next = current.copyWith(
        status: VisitStatus.completed,
        paymentState: PaymentState.paid,
        paymentOrderId: order.orderId,
        amountPaise: order.amountPaise,
        transactionRef: txn,
        paymentTime: paidAt,
        finishTime: now,
      );
      _closeTripFor(current);
    } else if (status.state == PaymentState.failed) {
      _orders[order.orderId] = stored.copyWith(state: PaymentState.failed);
      next = current.copyWith(
        status: VisitStatus.paymentFailed,
        paymentState: PaymentState.failed,
        paymentOrderId: order.orderId,
        amountPaise: order.amountPaise,
      );
    } else {
      _orders[order.orderId] = stored.copyWith(state: PaymentState.pending);
      next = current.copyWith(
        status: VisitStatus.paymentPending,
        paymentState: PaymentState.pending,
        paymentOrderId: order.orderId,
        amountPaise: order.amountPaise,
      );
    }

    _visits[next.id] = next;
    await _save();
    return next;
  }

  /// Payment success closes the driver's trip -> the Driver app closes too.
  void _closeTripFor(Visit v) {
    final i = _trips.indexWhere((t) =>
        (v.tripId != null && t.id == v.tripId) ||
        (!t.isClosed &&
            t.disposalLocationId == v.fstpId &&
            PlateUtils.compact(t.vehicleNumber) ==
                PlateUtils.compact(v.vehicleNumber)));
    if (i >= 0) _trips[i] = _trips[i].copyWith(status: 'completed');
  }

  // ------------------------------------------------------------------- logs
  @override
  Future<void> appendLog(VisitLog log) async {
    _logs.add(log);
    await _save();
  }

  @override
  Future<List<VisitLog>> listLogs(
    String siteId, {
    String? visitId,
    int limit = 200,
  }) async {
    final list = _logs
        .where((l) =>
            l.fstpId == siteId && (visitId == null || l.visitId == visitId))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.take(limit).toList();
  }

  // ============================================================================
  // DEMO CONSOLE ONLY (not part of FstpRepository, absent in live builds).
  // Simulates what the Admin portal and the Driver app do, so the FSTP app can
  // be verified end to end without those apps running.
  // ============================================================================

  List<FstpSite> get demoSites => List.unmodifiable(_sites);
  List<OpenTrip> get demoTrips => List.unmodifiable(_trips);
  List<RegisteredVehicle> get demoVehicles => List.unmodifiable(_vehicles);

  /// What the Admin portal does: set the amount drivers must pay at a site.
  Future<void> adminSetTariff(String siteId, int? paise) async {
    final i = _sites.indexWhere((s) => s.id == siteId);
    if (i < 0) return;
    _sites[i] = paise == null
        ? _sites[i].copyWith(clearTariff: true, tariffUpdatedAt: DateTime.now().toUtc())
        : _sites[i].copyWith(
            tariffPaise: paise,
            tariffUpdatedAt: DateTime.now().toUtc(),
          );
    await _save();
  }

  /// What the Admin portal's "Payment details" screen shows.
  List<LedgerRow> adminLedger() {
    final rows = <LedgerRow>[];
    final orders = _orders.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final o in orders) {
      final v = _visits[o.visitId];
      if (v == null) continue;
      rows.add(LedgerRow(
        visitId: v.id,
        tripCode: v.tripCode ?? '-',
        vehicleNumber: v.vehicleNumber,
        fstpName: v.fstpName,
        amountPaise: o.amountPaise,
        method: 'UPI (test)',
        state: o.state,
        reference: o.transactionRef ?? o.orderId,
        time: o.paidAt ?? o.createdAt,
        isTest: o.isTest,
      ));
    }
    return rows;
  }

  /// Wipes all demo visits / orders / logs and restores seed data.
  Future<void> resetDemoData() async {
    _visits.clear();
    _orders.clear();
    _logs.clear();
    _photos.clear();
    _sites = _seedSites();
    _trips = _seedTrips();
    await _prefs.remove(_kState);
    await _prefs.remove(_kPhotos);
  }
}
