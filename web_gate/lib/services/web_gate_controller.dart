import 'package:flutter/widgets.dart';
import 'package:panchayat_admin/core/config/backend_config.dart' as admin_cfg;
import 'package:panchayat_admin/services/panchayat_admin_store.dart'
    as admin_store;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:super_admin/core/config.dart' as sa_cfg;
import 'package:super_admin/models/models.dart' as sa_models;
import 'package:super_admin/services/demo_repository.dart' as sa_demo;
import 'package:super_admin/services/store.dart' as sa_store;
import 'package:super_admin/services/supabase_repository.dart' as sa_supa;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Active portal currently mounted inside the unified Web Gate.
enum GatePortalRole {
  none,
  panchayatAdmin,
  superAdmin,
}

/// Coordinates ID + Password login across the single Super Admin account and
/// all Super-Admin-created Panchayat Admin accounts on one localhost web app.
class WebGateController extends ChangeNotifier {
  WebGateController({
    SharedPreferences? prefs,
    String? initialUrl,
    String? initialAnonKey,
    bool? useSupabase,
  })  : _prefs = prefs,
        _demoDirectory = sa_demo.DemoRepository(prefs: prefs) {
    final savedUrl = prefs?.getString(_prefUrl) ??
        prefs?.getString('admin_supabase_url') ??
        prefs?.getString('super_admin_supabase_url');
    final savedKey = prefs?.getString(_prefAnonKey) ??
        prefs?.getString('admin_supabase_anon_key') ??
        prefs?.getString('super_admin_supabase_anon_key');

    _supabaseUrl = _firstNonEmpty([
      initialUrl,
      savedUrl,
      admin_cfg.AdminBackendConfig.defaultSupabaseUrl,
      sa_cfg.AppConfig.supabaseUrl,
    ]);
    _supabaseAnonKey = _firstNonEmpty([
      initialAnonKey,
      savedKey,
      admin_cfg.AdminBackendConfig.defaultSupabaseAnonKey,
      sa_cfg.AppConfig.supabaseAnonKey,
    ]);
    _useSupabase = (useSupabase ?? true) &&
        _supabaseUrl.isNotEmpty &&
        _supabaseAnonKey.isNotEmpty;
  }

  static const String _prefUrl = 'ssvms_gate_supabase_url';
  static const String _prefAnonKey = 'ssvms_gate_supabase_anon_key';

  final SharedPreferences? _prefs;
  final sa_demo.DemoRepository _demoDirectory;

  String _supabaseUrl = '';
  String _supabaseAnonKey = '';
  bool _useSupabase = false;
  bool _busy = false;
  String? _errorMessage;
  GatePortalRole _activeRole = GatePortalRole.none;

  admin_store.PanchayatAdminStore? _adminStore;
  sa_store.SuperAdminStore? _superAdminStore;
  final Set<String> _liveReadyIds = <String>{};
  bool _disposed = false;

  String get supabaseUrl => _supabaseUrl;
  String get supabaseAnonKey => _supabaseAnonKey;
  bool get hasCredentials =>
      _supabaseUrl.trim().isNotEmpty && _supabaseAnonKey.trim().isNotEmpty;
  bool get isRemote => _useSupabase && hasCredentials;
  bool get isBusy => _busy;
  String? get errorMessage => _errorMessage;
  GatePortalRole get activeRole => _activeRole;
  admin_store.PanchayatAdminStore? get adminStore => _adminStore;
  sa_store.SuperAdminStore? get superAdminStore => _superAdminStore;

  /// True in offline Demo mode, or in Live Supabase mode once that Login ID exists in app_profiles.
  bool isDemoIdAvailable(String loginId) =>
      !isRemote || _liveReadyIds.contains(loginId.trim().toUpperCase());

  /// Checks which sample Login IDs are already created in live Supabase.
  Future<void> refreshLiveDemoAvailability() async {
    if (!isRemote) return;
    try {
      await _ensureSupabaseInitialized();
      final client = Supabase.instance.client;
      final ids = <String>[
        sa_demo.DemoRepository.superAdminLoginId,
        for (final acct in _demoDirectory.cachedAdminAccounts) acct.loginId,
      ];
      final found = <String>{};
      for (final id in ids) {
        try {
          final lookup = await client.rpc(
            'resolve_gate_login_email',
            params: {'p_identifier': id},
          );
          if (lookup is List && lookup.isNotEmpty) {
            found.add(id.trim().toUpperCase());
          }
        } catch (_) {}
      }
      _liveReadyIds
        ..clear()
        ..addAll(found);
      if (!_disposed) notifyListeners();
    } catch (_) {}
  }

  /// All demo Panchayat Admin accounts provisioned by the single Super Admin.
  List<sa_models.PanchayatAdminAccount> get demoPanchayatAdmins =>
      _demoDirectory.cachedAdminAccounts;

  static String _firstNonEmpty(List<String?> values) {
    for (final v in values) {
      if (v != null && v.trim().isNotEmpty) {
        return v.trim();
      }
    }
    return '';
  }

  Future<bool> configureBackend({
    required String url,
    required String anonKey,
    required bool useSupabase,
  }) async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final cleanUrl = url.trim();
      final cleanKey = anonKey.trim();

      if (useSupabase && (cleanUrl.isEmpty || cleanKey.isEmpty)) {
        _errorMessage =
            'Enter both Supabase URL and Supabase Anon Key to enable Live mode.';
        return false;
      }

      await _prefs?.setString(_prefUrl, cleanUrl);
      await _prefs?.setString(_prefAnonKey, cleanKey);
      await _prefs?.setString('admin_supabase_url', cleanUrl);
      await _prefs?.setString('admin_supabase_anon_key', cleanKey);
      if (_prefs != null) {
        await sa_cfg.AppConfig.saveCredentials(
          _prefs,
          url: useSupabase ? cleanUrl : '',
          anonKey: useSupabase ? cleanKey : '',
        );
      }

      _supabaseUrl = cleanUrl;
      _supabaseAnonKey = cleanKey;
      _useSupabase = useSupabase && cleanUrl.isNotEmpty && cleanKey.isNotEmpty;

      if (_useSupabase) {
        await _ensureSupabaseInitialized();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Could not configure Supabase: $e';
      return false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _ensureSupabaseInitialized() async {
    try {
      await Supabase.initialize(
        url: _supabaseUrl,
        publishableKey: _supabaseAnonKey,
      );
    } catch (_) {
      // Already initialized in this isolate
    }
  }

  /// Signs in using Login ID (or Email) + Password in either Demo or Live Supabase mode.
  /// Routes automatically into the single Super Admin portal OR the specific
  /// Super-Admin-created Panchayat Admin portal.
  Future<bool> signInWithIdAndPassword({
    required String identifier,
    required String password,
  }) async {
    final cleanId = identifier.trim();
    if (cleanId.isEmpty || password.isEmpty) {
      _errorMessage = 'Enter your Login ID (or Email) and Password.';
      notifyListeners();
      return false;
    }

    if (!isRemote) {
      return _signInDemo(cleanId, password);
    }
    return _signInSupabase(cleanId, password);
  }

  Future<bool> _signInDemo(String cleanId, String password) async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final auth = _demoDirectory.authenticateGate(cleanId, password);
      if (auth.error != null) {
        _errorMessage = auth.error;
        return false;
      }

      if (auth.isSuperAdmin) {
        _disposePortals();
        // Share _demoDirectory so newly created Panchayats/Admins persist immediately!
        final store = sa_store.SuperAdminStore(_demoDirectory);
        _superAdminStore = store;
        _activeRole = GatePortalRole.superAdmin;
        await store.start();
        return true;
      }

      final acct = auth.adminAccount!;
      final panchayat = auth.panchayat!;
      _disposePortals();
      final store = admin_store.PanchayatAdminStore(prefs: _prefs);
      await store.attachDemoPanchayat(
        panchayatId: panchayat.id,
        panchayatName: panchayat.name,
        district: panchayat.district,
        adminName: acct.fullName.isNotEmpty ? acct.fullName : acct.loginId,
        adminEmail: acct.email,
        adminPhone: panchayat.contactPhone,
      );
      _adminStore = store;
      _activeRole = GatePortalRole.panchayatAdmin;
      return true;
    } catch (e) {
      _errorMessage = 'Demo sign-in failed: $e';
      return false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> _signInSupabase(String cleanId, String password) async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureSupabaseInitialized();
      final client = Supabase.instance.client;

      var resolvedEmail = '';
      var rpcChecked = false;
      try {
        final lookup = await client.rpc(
          'resolve_gate_login_email',
          params: {'p_identifier': cleanId},
        );
        rpcChecked = true;
        if (lookup is List && lookup.isNotEmpty) {
          final first = lookup.first as Map<String, dynamic>;
          final emailVal = (first['email'] ?? '') as String;
          if (emailVal.isNotEmpty) {
            resolvedEmail = emailVal.trim();
          }
        }
      } catch (_) {
        // Fallback cleanly to email login if pre-auth RPC is unavailable
      }

      if (resolvedEmail.isEmpty) {
        if (cleanId.contains('@') || !rpcChecked) {
          resolvedEmail = cleanId;
        } else {
          _errorMessage =
              'Login ID "$cleanId" has not been created yet. Sign in as SUPER-ADMIN first and create "$cleanId" under Panchayat & Admin Accounts.';
          return false;
        }
      }

      final res = await client.auth.signInWithPassword(
        email: resolvedEmail,
        password: password,
      );
      final uid = res.user?.id;
      if (uid == null) {
        _errorMessage = 'Sign-in failed. Please try again.';
        return false;
      }

      final profile = await client
          .from('app_profiles')
          .select('role, panchayat_id, full_name')
          .eq('auth_user_id', uid)
          .maybeSingle();

      if (profile == null) {
        await client.auth.signOut();
        _errorMessage =
            'Account has no app_profiles role. Only the Super Admin or Super-Admin-created Panchayat Admins may log in.';
        return false;
      }

      final role = (profile['role'] as String? ?? '').trim();
      final fullName = (profile['full_name'] as String? ?? '').trim();
      final panchayatId = (profile['panchayat_id'] as String? ?? '').trim();

      if (role == 'driver') {
        await client.auth.signOut();
        _errorMessage =
            'Vehicle/Driver accounts must log in via the SSVMS Vehicle Mobile App.';
        return false;
      }

      if (role == 'super_admin') {
        _disposePortals();
        final repo = sa_supa.SupabaseRepository(initialLabel: fullName);
        final store = sa_store.SuperAdminStore(repo);
        _superAdminStore = store;
        _activeRole = GatePortalRole.superAdmin;
        await store.start();
        return true;
      }

      if (role == 'panchayat_admin') {
        _disposePortals();
        final store = admin_store.PanchayatAdminStore(
          prefs: _prefs,
          config: admin_cfg.AdminBackendConfig(
            supabaseUrl: _supabaseUrl,
            supabaseAnonKey: _supabaseAnonKey,
          ),
        );
        final ok = await store.attachSupabaseSession(
          panchayatId: panchayatId,
          fullName: fullName.isNotEmpty ? fullName : resolvedEmail,
        );
        if (!ok) {
          _errorMessage =
              store.errorMessage ?? 'Could not open Panchayat Admin workspace.';
          store.dispose();
          return false;
        }
        _adminStore = store;
        _activeRole = GatePortalRole.panchayatAdmin;
        return true;
      }

      await client.auth.signOut();
      _errorMessage = 'Unrecognized portal role "$role".';
      return false;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } on PostgrestException catch (e) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
      _errorMessage = 'Database error: ${e.message}';
      return false;
    } catch (e) {
      _errorMessage = 'Could not reach Supabase server: $e';
      return false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Signs out cleanly from whichever portal is active and returns to the Web Gate.
  Future<void> signOut() async {
    _superAdminStore?.stop();
    if (_adminStore != null) {
      await _adminStore!.signOut();
    }
    if (isRemote) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
    }
    _disposePortals();
    _activeRole = GatePortalRole.none;
    _errorMessage = null;
    if (!_disposed) notifyListeners();
    refreshLiveDemoAvailability();
  }

  void _disposePortals() {
    final oldAdmin = _adminStore;
    final oldSuper = _superAdminStore;
    _adminStore = null;
    _superAdminStore = null;
    if (oldAdmin != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => oldAdmin.dispose());
    }
    if (oldSuper != null) {
      oldSuper.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) => oldSuper.dispose());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _adminStore?.dispose();
    _superAdminStore?.stop();
    _superAdminStore?.dispose();
    super.dispose();
  }
}
