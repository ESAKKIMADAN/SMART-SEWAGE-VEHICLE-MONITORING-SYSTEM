/// Runtime & compile-time configuration for the FSTP Security app.
///
/// Nothing secret lives here. The Supabase URL and the public ANON key are
/// injected at build time (same way as the Driver app):
///
///   flutter run -d chrome --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
///
/// When they are missing the app runs in clearly-labelled DEMO mode with
/// local test data. Payment gateway secret keys must NEVER be put in the app.
class FstpConfig {
  FstpConfig._();

  static const String appName = 'FSTP Security';
  static const String appSubtitle = 'Chengalpattu Smart Sewage Vehicle Monitoring';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  /// TEST PAYMENT MODE.
  ///
  /// true  -> MockPaymentGateway, "TEST PAYMENT" label, Success/Failed/Pending
  ///          test buttons (no real money moves).
  /// false -> live build: test buttons are removed and the amount MUST come
  ///          from the Admin-set tariff. Build with
  ///          `--dart-define=FSTP_TEST_MODE=false`.
  static const bool testMode = bool.fromEnvironment(
    'FSTP_TEST_MODE',
    defaultValue: true,
  );

  /// Used ONLY in test mode when Admin has not set a tariff for the site yet.
  /// In a live build a missing tariff blocks payment.
  static const int fallbackTestAmountPaise = 30000; // Rs 300

  /// Private storage bucket shared with the Driver app (disposal photos).
  static const String photoBucket = 'disposal-photos';

  static const Duration paymentPollInterval = Duration(seconds: 3);
  static const Duration tariffRefreshInterval = Duration(seconds: 20);
  static const Duration pendingSyncInterval = Duration(seconds: 15);
}
