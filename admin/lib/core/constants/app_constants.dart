/// Application-wide constants for the Panchayat Administration Portal.
class AppConstants {
  AppConstants._();

  static const String appName = 'SMART SEWAGE VEHICLE MONITORING SYSTEM';
  static const String appShortName = 'SSVMS';
  static const String portalSubtitle = 'PANCHAYAT ADMINISTRATION PORTAL';
  static const String demoBannerText =
      'DEMO MODE — Showing aligned Chengalpattu sample data. Connect Supabase in Settings to sync live.';

  // Aligned Chengalpattu Panchayat ID across Driver, Admin & Super Admin.
  static const String defaultPanchayatId = 'chengalpattu-panchayat-01';
  static const String defaultPanchayatName =
      'Chengalpattu / Maraimalai Nagar Panchayat';
  static const String defaultPanchayatCode = 'CGL-MMN-001';
  static const String defaultDistrict = 'Chengalpattu District, Tamil Nadu';

  // Default Administrator Profile
  static const String defaultAdminId = 'admin-santhosh-01';
  static const String defaultAdminName = 'Santhosh Kumar';
  static const String defaultAdminRole = 'Panchayat Administrator';
  static const String defaultAdminEmail = 'admin@chengalpattu.gov.in';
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
