import 'package:flutter/widgets.dart';
import 'package:panchayat_admin/core/config/backend_config.dart' as admin_cfg;
import 'package:panchayat_admin/services/panchayat_admin_store.dart'
    as admin_store;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:super_admin/core/config.dart' as sa_cfg;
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

/// Coordinates authentication, backend connection settings, and role routing
/// between Panchayat Admin and Super Admin on one single localhost web app.
class WebGateController extends ChangeNotifier {
  WebGateController({
    SharedPreferences? prefs,
    String? initialUrl,
    String? initialAnonKey,
  }) : _prefs = prefs {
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
    _useSupabase = _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;
  }

  static const String _prefUrl = 'ssvms_gate_supabase_url';
  static const String _prefAnonKey = 'ssvms_gate_supabase_anon_key';

  final SharedPreferences? _prefs;

  String _supabaseUrl = '';
  String _supabaseAnonKey = '';
  bool _useSupabase = false;
  bool _busy = false;
  String? _errorMessage;
  GatePortalRole _activeRole = GatePortalRole.none;

  admin_store.PanchayatAdminStore? _adminStore;
  sa_store.SuperAdminStore? _superAdminStore;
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

  /// Signs into Demo mode as Panchayat Admin (Chengalpattu fleet).
  Future<void> enterDemoAsPanchayatAdmin() async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _disposePortals();
      final store = admin_store.PanchayatAdminStore(prefs: _prefs);
      await store.signIn(email: '', password: '');
      _adminStore = store;
      _activeRole = GatePortalRole.panchayatAdmin;
    } catch (e) {
      _errorMessage = 'Could not launch Panchayat Admin demo: $e';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Signs into Demo mode as District Super Admin (Collector Office).
  Future<void> enterDemoAsSuperAdmin() async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _disposePortals();
      final store = sa_store.SuperAdminStore(sa_demo.DemoRepository());
      _superAdminStore = store;
      _activeRole = GatePortalRole.superAdmin;
      await store.start();
    } catch (e) {
      _errorMessage = 'Could not launch Super Admin demo: $e';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Authenticates once against Supabase and routes automatically based on
  /// `public.app_profiles.role` (`panchayat_admin` vs `super_admin`).
  Future<bool> signInWithSupabase({
    required String email,
    required String password,
    GatePortalRole? preferredPortal,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.isEmpty) {
      _errorMessage = 'Enter your email and password.';
      notifyListeners();
      return false;
    }

    _busy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureSupabaseInitialized();
      final client = Supabase.instance.client;
      final res = await client.auth.signInWithPassword(
        email: cleanEmail,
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
            'Account exists, but has no app_profiles row. Ask Super Admin to assign a role.';
        return false;
      }

      final role = (profile['role'] as String? ?? '').trim();
      final fullName = (profile['full_name'] as String? ?? '').trim();
      final panchayatId = (profile['panchayat_id'] as String? ?? '').trim();

      if (role == 'driver') {
        await client.auth.signOut();
        _errorMessage =
            'Driver accounts must log in via the SSVMS Driver Mobile App.';
        return false;
      }

      if (role == 'super_admin' &&
          preferredPortal != GatePortalRole.panchayatAdmin) {
        _disposePortals();
        final repo = sa_supa.SupabaseRepository(initialLabel: fullName);
        final store = sa_store.SuperAdminStore(repo);
        _superAdminStore = store;
        _activeRole = GatePortalRole.superAdmin;
        await store.start();
        return true;
      }

      if (role == 'panchayat_admin' ||
          (role == 'super_admin' &&
              preferredPortal == GatePortalRole.panchayatAdmin)) {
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
          fullName: fullName.isNotEmpty ? fullName : cleanEmail,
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
