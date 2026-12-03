/// Compile-time & runtime Supabase backend config for Panchayat Admin Portal.
class AdminBackendConfig {
  const AdminBackendConfig({
    this.supabaseUrl = defaultSupabaseUrl,
    this.supabaseAnonKey = defaultSupabaseAnonKey,
    this.refreshSeconds = 30,
  });

  static const String defaultSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String defaultSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  final String supabaseUrl;
  final String supabaseAnonKey;
  final int refreshSeconds;

  bool get hasSupabaseCredentials =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  AdminBackendConfig copyWith({
    String? supabaseUrl,
    String? supabaseAnonKey,
    int? refreshSeconds,
  }) {
    return AdminBackendConfig(
      supabaseUrl: supabaseUrl ?? this.supabaseUrl,
      supabaseAnonKey: supabaseAnonKey ?? this.supabaseAnonKey,
      refreshSeconds: refreshSeconds ?? this.refreshSeconds,
    );
  }
}
