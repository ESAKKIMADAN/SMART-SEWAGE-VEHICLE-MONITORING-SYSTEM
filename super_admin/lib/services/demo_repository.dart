import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'repository.dart';

/// Auth result for unified Demo ID + Password sign-in.
class DemoGateAuthResult {
  const DemoGateAuthResult({
    this.isSuperAdmin = false,
    this.panchayat,
    this.adminAccount,
    this.error,
  });

  final bool isSuperAdmin;
  final Panchayat? panchayat;
  final PanchayatAdminAccount? adminAccount;
  final String? error;
}

/// Persistent sample data & Demo ID/Password directory:
/// enforces ONLY ONE Super Admin (`SUPER-ADMIN`), while Panchayat Admins
/// are created & managed exclusively inside Super Admin -> Panchayats.
class DemoRepository implements SuperAdminRepository {
  DemoRepository({SharedPreferences? prefs}) : _prefs = prefs {
    final now = DateTime.now();
    _panchayats = [
      const Panchayat(
        id: 'chengalpattu-panchayat-01',
        name: 'Chengalpattu / Maraimalai Nagar',
        district: 'Chengalpattu',
        contactName: 'Santhosh Kumar',
        contactPhone: '+91 94430 11204',
        contactEmail: 'admin@chengalpattu.gov.in',
        adminLoginId: 'CGL-ADMIN-01',
      ),
      const Panchayat(
        id: 'p-gdp',
        name: 'Guduvancheri',
        district: 'Chengalpattu',
        contactName: 'R. Meena',
        contactPhone: '+91 98400 22110',
        contactEmail: 'admin@guduvancheri.gov.in',
        adminLoginId: 'GDP-ADMIN-02',
      ),
      const Panchayat(
        id: 'p-tmb',
        name: 'Tambaram Rural',
        district: 'Chengalpattu',
        status: PanchayatStatus.suspended,
        contactName: 'K. Arul',
        contactPhone: '+91 97890 33445',
      ),
    ];

    _adminAccounts = [
      const PanchayatAdminAccount(
        panchayatId: 'chengalpattu-panchayat-01',
        loginId: 'CGL-ADMIN-01',
        email: 'admin@chengalpattu.gov.in',
        fullName: 'Santhosh Kumar',
        password: defaultAdminPassword,
      ),
      const PanchayatAdminAccount(
        panchayatId: 'p-gdp',
        loginId: 'GDP-ADMIN-02',
        email: 'admin@guduvancheri.gov.in',
        fullName: 'R. Meena',
        password: defaultAdminPassword,
      ),
    ];

    _restoreFromPrefs();

    Vehicle v(String id, String pid, String reg, VehicleStatus s, String? driver, double? lat, double? lng,
            int minsAgo, {int insDays = 200}) =>
        Vehicle(
          id: id,
          panchayatId: pid,
          registrationNumber: reg,
          vehicleType: 'Vacuum Suction Tanker',
          capacityLitres: 6000,
          ownerName: reg == 'TN-19-SV-1042' ? 'K. Murugan (Chengalpattu Fleet)' : 'Owner of $reg',
          assignedDriverName: driver,
          insuranceExpiry: now.add(Duration(days: insDays)),
          fitnessExpiry: now.add(const Duration(days: 300)),
          status: s,
          lat: lat,
          lng: lng,
          lastLocationUpdate: lat == null ? null : now.subtract(Duration(minutes: minsAgo)),
        );

    _vehicles = [
      v('veh-01', 'chengalpattu-panchayat-01', 'TN-19-SV-1042', VehicleStatus.assigned, 'Madan Kumar', 12.6995, 79.9685, 1),
      v('veh-02', 'chengalpattu-panchayat-01', 'TN-19-SV-1043', VehicleStatus.onTrip, 'Senthil Nathan', 12.8012, 80.0290, 2),
      v('v3', 'chengalpattu-panchayat-01', 'TN 19 CD 3456', VehicleStatus.maintenance, null, null, null, 0, insDays: 12),
      v('v4', 'p-gdp', 'TN 11 EF 4567', VehicleStatus.onTrip, 'Selvam', 12.8450, 80.0600, 2),
      v('v5', 'p-gdp', 'TN 11 EF 5678', VehicleStatus.assigned, 'Ravi', 12.8400, 80.0580, 45),
      v('v6', 'p-tmb', 'TN 21 GH 6789', VehicleStatus.inactive, null, 12.9200, 80.1200, 300),
    ];

    Trip t(String id, String pid, String code, String veh, String drv, TripStatus s, int hoursAgo,
            {int progress = 0, bool photo = false, bool liveScan = false, Verification ver = Verification.pending}) =>
        Trip(
          id: id,
          panchayatId: pid,
          tripCode: code,
          vehicleNumber: veh,
          driverName: drv,
          collectionLocation: 'Ward 4, Chengalpattu',
          disposalLocationName: 'Chengalpattu FSTP & STP Plant',
          scheduledAt: now.subtract(Duration(hours: hoursAgo)),
          status: s,
          progressPercent: progress,
          disposalPhotoPath: liveScan
              ? 'live-scanner://$veh/1733224800'
              : (photo ? '$pid/$id.jpg' : ''),
          mlVerified: liveScan || photo,
          mlLabels: (liveScan || photo) ? 'Sewage Tanker Vehicle (92%) • Disposal Plant' : '',
          mlConfidence: (liveScan || photo) ? 0.92 : 0.0,
          verification: ver,
        );

    _trips = [
      t('trip-01', 'chengalpattu-panchayat-01', 'TRP-CGL-101', 'TN-19-SV-1042', 'Madan Kumar', TripStatus.assigned, 0),
      t('trip-02', 'chengalpattu-panchayat-01', 'TRP-CGL-102', 'TN-19-SV-1043', 'Senthil Nathan', TripStatus.inTransit, 1, progress: 65),
      t('t3', 'p-gdp', 'TRP-1003', 'TN 11 EF 4567', 'Selvam', TripStatus.disposalPending, 2, progress: 90),
      t('trip-00', 'chengalpattu-panchayat-01', 'TRP-CGL-098', 'TN-19-SV-1042', 'Madan Kumar', TripStatus.completed, 5, progress: 100, liveScan: true),
      t('t5', 'p-gdp', 'TRP-1000', 'TN 11 EF 5678', 'Ravi', TripStatus.completed, 6, progress: 100, photo: true, ver: Verification.approved),
      t('t6', 'chengalpattu-panchayat-01', 'TRP-0999', 'TN-19-SV-1043', 'Senthil Nathan', TripStatus.completed, 8, progress: 100, photo: true, ver: Verification.rejected),
      t('t7', 'p-tmb', 'TRP-0995', 'TN 21 GH 6789', 'Kumar', TripStatus.cancelled, 30),
    ];

    AlertItem a(String id, String pid, AlertType type, AlertSeverity sev, String veh, String drv, String msg, int minsAgo,
            {bool resolved = false}) =>
        AlertItem(
          id: id,
          panchayatId: pid,
          type: type,
          severity: sev,
          vehicleNumber: veh,
          driverName: drv,
          message: msg,
          createdAt: now.subtract(Duration(minutes: minsAgo)),
          isResolved: resolved,
          resolutionRemarks: resolved ? 'Verified by supervisor.' : '',
        );

    _alerts = [
      a('a1', 'chengalpattu-panchayat-01', AlertType.unexpectedStoppage, AlertSeverity.critical, 'TN-19-SV-1043', 'Senthil Nathan',
          'Vehicle stopped for more than 3 minutes during trip.', 12),
      a('a2', 'chengalpattu-panchayat-01', AlertType.tripDelay, AlertSeverity.warning, 'TN-19-SV-1043', 'Senthil Nathan',
          'Trip running 25 minutes behind schedule.', 40),
      a('a3', 'p-tmb', AlertType.unauthorisedDisposal, AlertSeverity.critical, 'TN 21 GH 6789', 'Kumar',
          'Disposal photo taken outside authorised geofence.', 4000),
      a('a4', 'chengalpattu-panchayat-01', AlertType.maintenanceReminder, AlertSeverity.information, 'TN-19-SV-1042', 'Madan Kumar',
          'Fitness certificate renewal due within 22 days.', 600, resolved: true),
    ];
  }

  /// Single fixed Super Admin account (no second Super Admin can be created).
  static const String superAdminLoginId = 'SUPER-ADMIN';
  static const String superAdminEmail = 'superadmin@ssvms.gov.in';
  static const String superAdminPassword = 'superadmin123';
  static const String superAdminName = 'District Collector (Super Admin)';
  static const String defaultAdminPassword = 'admin123';

  static const String _prefPanchayats = 'ssvms_demo_panchayats';
  static const String _prefAdmins = 'ssvms_demo_admin_accounts';

  final SharedPreferences? _prefs;
  late List<Panchayat> _panchayats;
  late List<PanchayatAdminAccount> _adminAccounts;
  late List<Vehicle> _vehicles;
  late List<Trip> _trips;
  late List<AlertItem> _alerts;

  void _restoreFromPrefs() {
    if (_prefs == null) return;
    final pRaw = _prefs.getString(_prefPanchayats);
    if (pRaw != null && pRaw.isNotEmpty) {
      try {
        final decoded = (jsonDecode(pRaw) as List).cast<Map<String, dynamic>>();
        _panchayats = decoded.map(Panchayat.fromMap).toList();
      } catch (_) {}
    }
    final aRaw = _prefs.getString(_prefAdmins);
    if (aRaw != null && aRaw.isNotEmpty) {
      try {
        final decoded = (jsonDecode(aRaw) as List).cast<Map<String, dynamic>>();
        _adminAccounts = decoded.map(PanchayatAdminAccount.fromMap).toList();
      } catch (_) {}
    }
  }

  Future<void> _saveToPrefs() async {
    if (_prefs == null) return;
    await _prefs.setString(
      _prefPanchayats,
      jsonEncode(_panchayats.map((p) => p.toMap()).toList()),
    );
    await _prefs.setString(
      _prefAdmins,
      jsonEncode(
        _adminAccounts.map((a) => a.toMap(includePassword: true)).toList(),
      ),
    );
  }

  /// Validates ID/Email + Password across the single Super Admin and all
  /// Super-Admin-created Panchayat Admin accounts.
  DemoGateAuthResult authenticateGate(String identifier, String password) {
    final id = identifier.trim().toLowerCase();
    if (id.isEmpty || password.isEmpty) {
      return const DemoGateAuthResult(
        error: 'Enter your Login ID (or Email) and Password.',
      );
    }

    if (id == superAdminLoginId.toLowerCase() ||
        id == superAdminEmail.toLowerCase()) {
      if (password != superAdminPassword) {
        return const DemoGateAuthResult(
          error: 'Invalid password for Super Admin account.',
        );
      }
      return const DemoGateAuthResult(isSuperAdmin: true);
    }

    for (final account in _adminAccounts) {
      final matchesId = account.loginId.trim().toLowerCase() == id ||
          (account.email.trim().isNotEmpty &&
              account.email.trim().toLowerCase() == id);
      if (matchesId) {
        if (account.password != password) {
          return const DemoGateAuthResult(
            error: 'Invalid password for Panchayat Admin account.',
          );
        }
        final panchayat = _panchayats.firstWhere(
          (p) => p.id == account.panchayatId,
          orElse: () => Panchayat(
            id: account.panchayatId,
            name: account.panchayatId,
            district: 'Chengalpattu',
            contactName: account.fullName,
            contactEmail: account.email,
            adminLoginId: account.loginId,
          ),
        );
        if (panchayat.status == PanchayatStatus.suspended) {
          return DemoGateAuthResult(
            error:
                '${panchayat.name} is currently suspended by the Super Admin.',
          );
        }
        return DemoGateAuthResult(
          panchayat: panchayat,
          adminAccount: account,
        );
      }
    }

    return const DemoGateAuthResult(
      error:
          'Account not found. Super Admin must first create this Panchayat Admin ID & Password.',
    );
  }

  List<PanchayatAdminAccount> get cachedAdminAccounts =>
      List.unmodifiable(_adminAccounts);

  @override
  bool get isDemo => true;

  @override
  String get userLabel => superAdminName;

  @override
  Future<String?> signIn(String email, String password) async {
    final res = authenticateGate(email, password);
    if (res.error != null) return res.error;
    if (!res.isSuperAdmin) {
      return 'Only the single Super Admin account can access this portal.';
    }
    return null;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<List<Panchayat>> panchayats() async => List.of(_panchayats);

  @override
  Future<void> createPanchayat(Panchayat p) async {
    _panchayats = [..._panchayats, p];
    await _saveToPrefs();
  }

  @override
  Future<void> updatePanchayat(Panchayat p) async {
    _panchayats = [for (final x in _panchayats) x.id == p.id ? p : x];
    await _saveToPrefs();
  }

  @override
  Future<List<PanchayatAdminAccount>> panchayatAdmins() async =>
      List.of(_adminAccounts);

  @override
  Future<void> provisionPanchayatAdmin({
    required String panchayatId,
    required String loginId,
    required String email,
    required String password,
    required String fullName,
  }) async {
    final cleanLogin = loginId.trim().toUpperCase();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanLogin.isEmpty || cleanEmail.isEmpty) {
      throw ArgumentError('Both Login ID and Email are required.');
    }
    if (cleanLogin == superAdminLoginId || cleanEmail == superAdminEmail) {
      throw StateError('Only one Super Admin account is permitted.');
    }
    final duplicate = _adminAccounts.any(
      (a) =>
          a.panchayatId != panchayatId &&
          (a.loginId.toUpperCase() == cleanLogin ||
              a.email.toLowerCase() == cleanEmail),
    );
    if (duplicate) {
      throw StateError(
        'Login ID "$cleanLogin" or email "$cleanEmail" is already assigned to another Panchayat.',
      );
    }

    final existingIdx =
        _adminAccounts.indexWhere((a) => a.panchayatId == panchayatId);
    final effectivePassword = password.trim().isNotEmpty
        ? password
        : (existingIdx >= 0
            ? _adminAccounts[existingIdx].password
            : defaultAdminPassword);
    if (effectivePassword.isEmpty) {
      throw ArgumentError('Password is required for a new Panchayat Admin.');
    }

    final nextAccount = PanchayatAdminAccount(
      panchayatId: panchayatId,
      loginId: cleanLogin,
      email: cleanEmail,
      fullName: fullName.trim(),
      password: effectivePassword,
    );
    if (existingIdx >= 0) {
      _adminAccounts = [
        for (var i = 0; i < _adminAccounts.length; i++)
          i == existingIdx ? nextAccount : _adminAccounts[i],
      ];
    } else {
      _adminAccounts = [..._adminAccounts, nextAccount];
    }

    _panchayats = [
      for (final p in _panchayats)
        p.id == panchayatId
            ? p.copyWith(
                adminLoginId: cleanLogin,
                contactEmail: cleanEmail,
                contactName:
                    fullName.trim().isNotEmpty ? fullName.trim() : p.contactName,
              )
            : p,
    ];
    await _saveToPrefs();
  }

  @override
  Future<List<Vehicle>> vehicles() async => List.of(_vehicles);

  @override
  Future<List<Trip>> trips() async => List.of(_trips);

  @override
  Future<List<AlertItem>> alerts() async => List.of(_alerts);

  @override
  Future<void> resolveAlert(String id, String remarks) async =>
      _alerts = [for (final x in _alerts) x.id == id ? x.resolved(remarks) : x];

  @override
  Future<String?> photoUrl(String storagePath) async => null;

  @override
  void Function() listenForChanges(void Function() onChange) => () {};
}
