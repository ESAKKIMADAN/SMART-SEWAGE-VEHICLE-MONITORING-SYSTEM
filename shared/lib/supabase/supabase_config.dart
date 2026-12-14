/// Shared Supabase configuration helper.
///
/// Values are injected at compile/run time from the root `.env` file via:
/// `flutter run --dart-define-from-file=../.env`
/// `flutter build apk --release --dart-define-from-file=../.env`
class SharedSupabaseConfig {
  SharedSupabaseConfig._();

  static const String projectUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String disposalPhotoBucket = 'disposal-photos';
}
