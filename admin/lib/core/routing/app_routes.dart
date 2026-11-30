import 'package:flutter/material.dart';

/// All 12 navigation modules in the Panchayat Administration Portal.
enum AppRoute {
  dashboard(
    title: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  vehicles(
    title: 'Vehicle Management',
    icon: Icons.local_shipping_outlined,
    selectedIcon: Icons.local_shipping,
  ),
  owners(
    title: 'Owner Management',
    icon: Icons.business_outlined,
    selectedIcon: Icons.business,
  ),
  drivers(
    title: 'Driver Management',
    icon: Icons.badge_outlined,
    selectedIcon: Icons.badge,
  ),
  disposalLocations(
    title: 'Disposal Locations',
    icon: Icons.pin_drop_outlined,
    selectedIcon: Icons.pin_drop,
  ),
  tripAssignment(
    title: 'Trip Assignment',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment,
  ),
  liveMonitoring(
    title: 'Live Vehicle Monitoring',
    icon: Icons.gps_fixed_outlined,
    selectedIcon: Icons.gps_fixed,
  ),
  tripHistory(
    title: 'Trip History',
    icon: Icons.history_outlined,
    selectedIcon: Icons.history,
  ),
  disposalVerification(
    title: 'Disposal Verification',
    icon: Icons.verified_outlined,
    selectedIcon: Icons.verified,
  ),
  alerts(
    title: 'Alerts & Notifications',
    icon: Icons.notifications_active_outlined,
    selectedIcon: Icons.notifications_active,
  ),
  reports(
    title: 'Reports',
    icon: Icons.analytics_outlined,
    selectedIcon: Icons.analytics,
  ),
  settings(
    title: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  );

  const AppRoute({
    required this.title,
    required this.icon,
    required this.selectedIcon,
  });

  final String title;
  final IconData icon;
  final IconData selectedIcon;
}
