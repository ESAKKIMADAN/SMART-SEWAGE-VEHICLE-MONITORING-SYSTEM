import 'package:shared_preferences/shared_preferences.dart';

/// Build-time & runtime configuration. Pass with:
/// flutter run -d chrome --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// or configure directly on the login screen (stored in SharedPreferences).
class AppConfig {
  AppConfig._();

  static const appName = 'SMART SEWAGE VEHICLE MONITORING SYSTEM';
  static const portal = 'COLLECTOR OFFICE – SUPER ADMIN';

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const _prefUrl = 'super_admin_supabase_url';
  static const _prefKey = 'super_admin_supabase_key';

  static ({String url, String anonKey}) loadSaved(SharedPreferences prefs) {
    final savedUrl = prefs.getString(_prefUrl);
    final savedKey = prefs.getString(_prefKey);
    return (
      url: (savedUrl != null && savedUrl.isNotEmpty) ? savedUrl : supabaseUrl,
      anonKey:
          (savedKey != null && savedKey.isNotEmpty) ? savedKey : supabaseAnonKey,
    );
  }

  static Future<void> saveCredentials(
    SharedPreferences prefs, {
    required String url,
    required String anonKey,
  }) async {
    await prefs.setString(_prefUrl, url.trim());
    await prefs.setString(_prefKey, anonKey.trim());
  }

  static bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  /// Private storage bucket used by the driver app for disposal photos.
  static const photoBucket = 'disposal-photos';

  /// Automatic refresh interval (also covers missed realtime events).
  static const refreshSeconds = 30;

  /// A vehicle with no GPS update for this long is shown as "Offline".
  static const gpsStaleMinutes = 10;

  /// Layout breakpoint for permanent sidebar.
  static const desktopBreakpoint = 1000.0;
}
