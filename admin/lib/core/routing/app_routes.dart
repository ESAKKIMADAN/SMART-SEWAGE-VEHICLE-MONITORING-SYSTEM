import 'package:flutter/material.dart';

/// Navigation modules in the Panchayat Administration Portal.
enum AppRoute {
  dashboard(
    title: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  fleetManagement(
    title: 'Fleet & Driver Management',
    icon: Icons.local_shipping_outlined,
    selectedIcon: Icons.local_shipping,
  ),
  owners(
    title: 'Owner Management',
    icon: Icons.business_outlined,
    selectedIcon: Icons.business,
  ),
  disposalLocations(
    title: 'FSTP / Disposal Sites',
    icon: Icons.pin_drop_outlined,
    selectedIcon: Icons.pin_drop,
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
  payments(
    title: 'Payment Details',
    icon: Icons.payments_outlined,
    selectedIcon: Icons.payments,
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
