/// Application-wide constants for the Panchayat Administration Portal.
class AppConstants {
  AppConstants._();

  static const String appName = 'SMART SEWAGE VEHICLE MONITORING SYSTEM';
  static const String appShortName = 'SSVMS';
  static const String portalSubtitle = 'PANCHAYAT ADMINISTRATION PORTAL';
  static const String demoBannerText =
      'DEMONSTRATION MODE — Showing local sample data. Not connected to live GPS or Supabase.';

  // Default Panchayat context (scoped for multi-Panchayat / RLS readiness)
  static const String defaultPanchayatId = 'panchayat-tn-001';
  static const String defaultPanchayatName = 'Maraimalai Nagar Panchayat';
  static const String defaultPanchayatCode = 'DEMO-CGL-MMN-001';
  static const String defaultDistrict = 'Chengalpattu District, Tamil Nadu';

  // Default Administrator Profile (UI display only; no auth secrets)
  static const String defaultAdminId = 'admin-santhosh-01';
  static const String defaultAdminName = 'Santhosh Kumar';
  static const String defaultAdminRole = 'Panchayat Administrator';
  static const String defaultAdminEmail = 'admin@maraimalainagar.example';
  static const String defaultAdminPhone = '+91 94430 11204';

  // Responsive layout breakpoints
  static const double desktopBreakpoint = 1100;
  static const double tabletBreakpoint = 720;

  // Spacing & radii
  static const double sidebarWidth = 260;
  static const double cardRadius = 12;
  static const double pagePadding = 24;
  static const double sectionGap = 20;
}
