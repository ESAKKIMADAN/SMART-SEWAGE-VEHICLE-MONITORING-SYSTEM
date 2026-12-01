/// Build-time configuration. Pass with:
/// flutter run -d chrome --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Without both values the app runs in demo mode with sample data.
class AppConfig {
  AppConfig._();

  static const appName = 'SMART SEWAGE VEHICLE MONITORING SYSTEM';
  static const portal = 'COLLECTOR OFFICE – SUPER ADMIN';

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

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
