/// Runtime & compile-time configuration for the Driver app backend.
class BackendConfig {
  const BackendConfig({
    this.supabaseUrl = defaultSupabaseUrl,
    this.supabaseAnonKey = defaultSupabaseAnonKey,
    this.stoppageThresholdSeconds = 180,
    this.stoppageSpeedThresholdMps = 0.5,
    this.gpsIntervalSeconds = 5,
    this.gpsDistanceFilterMeters = 5,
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

  /// Duration in seconds a vehicle must remain stationary during an active
  /// trip before triggering an automatic stoppage warning.
  final int stoppageThresholdSeconds;

  /// Speed below which the vehicle is considered stationary (meters/second).
  final double stoppageSpeedThresholdMps;

  /// Interval in seconds between GPS backend sync attempts.
  final int gpsIntervalSeconds;

  /// Minimum movement in meters before emitting a new GPS update.
  final int gpsDistanceFilterMeters;

  bool get hasSupabaseCredentials =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  BackendConfig copyWith({
    String? supabaseUrl,
    String? supabaseAnonKey,
    int? stoppageThresholdSeconds,
    double? stoppageSpeedThresholdMps,
    int? gpsIntervalSeconds,
    int? gpsDistanceFilterMeters,
  }) {
    return BackendConfig(
      supabaseUrl: supabaseUrl ?? this.supabaseUrl,
      supabaseAnonKey: supabaseAnonKey ?? this.supabaseAnonKey,
      stoppageThresholdSeconds:
          stoppageThresholdSeconds ?? this.stoppageThresholdSeconds,
      stoppageSpeedThresholdMps:
          stoppageSpeedThresholdMps ?? this.stoppageSpeedThresholdMps,
      gpsIntervalSeconds: gpsIntervalSeconds ?? this.gpsIntervalSeconds,
      gpsDistanceFilterMeters:
          gpsDistanceFilterMeters ?? this.gpsDistanceFilterMeters,
    );
  }
}
