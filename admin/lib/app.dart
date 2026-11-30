import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'pages/alerts/alerts_page.dart';
import 'pages/assignments/trip_assignment_page.dart';
import 'pages/dashboard/dashboard_page.dart';
import 'pages/disposal_points/disposal_locations_page.dart';
import 'pages/live_gps/live_monitoring_page.dart';
import 'pages/owners_drivers/drivers_page.dart';
import 'pages/owners_drivers/owners_page.dart';
import 'pages/photos/disposal_verification_page.dart';
import 'pages/reports/reports_page.dart';
import 'pages/settings/settings_page.dart';
import 'pages/trip_history/trip_history_page.dart';
import 'pages/vehicles/vehicles_page.dart';
import 'services/panchayat_admin_store.dart';
import 'widgets/common_dialog.dart';
import 'widgets/sidebar.dart';
import 'widgets/top_navigation.dart';

/// Root Material 3 application widget for the Panchayat Admin Portal.
class PanchayatAdminApp extends StatefulWidget {
  const PanchayatAdminApp({super.key});

  @override
  State<PanchayatAdminApp> createState() => _PanchayatAdminAppState();
}

class _PanchayatAdminAppState extends State<PanchayatAdminApp> {
  final PanchayatAdminStore _store = PanchayatAdminStore();
  AppRoute _selectedRoute = AppRoute.dashboard;
  String _quickSearchQuery = '';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  void _navigateTo(AppRoute route, {String searchQuery = ''}) {
    setState(() {
      _selectedRoute = route;
      _quickSearchQuery = searchQuery;
    });
  }

  void _handleQuickSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    if (trimmed.toUpperCase().startsWith('TRP-')) {
      _navigateTo(AppRoute.tripHistory, searchQuery: trimmed);
    } else {
      _navigateTo(AppRoute.vehicles, searchQuery: trimmed);
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    final ok = await CommonDialog.confirm(
      context,
      title: 'Logout Confirmation',
      message:
          'Are you sure you want to sign out of the Panchayat Administration Portal?',
      confirmLabel: 'Logout',
    );
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Demo session ended. Real sign-out will use Supabase Auth once connected.'),
        ),
      );
      _navigateTo(AppRoute.dashboard);
    }
  }

  Widget _buildActivePage() {
    return switch (_selectedRoute) {
      AppRoute.dashboard => DashboardPage(
          store: _store,
          onNavigate: (r) => _navigateTo(r),
        ),
      AppRoute.vehicles => VehiclesPage(
          store: _store,
          initialQuery: _quickSearchQuery,
        ),
      AppRoute.owners => OwnersPage(store: _store),
      AppRoute.drivers => DriversPage(store: _store),
      AppRoute.disposalLocations => DisposalLocationsPage(store: _store),
      AppRoute.tripAssignment => TripAssignmentPage(store: _store),
      AppRoute.liveMonitoring => LiveMonitoringPage(store: _store),
      AppRoute.tripHistory => TripHistoryPage(
          store: _store,
          initialQuery: _quickSearchQuery,
        ),
      AppRoute.disposalVerification =>
        DisposalVerificationPage(store: _store),
      AppRoute.alerts => AlertsPage(store: _store),
      AppRoute.reports => ReportsPage(store: _store),
      AppRoute.settings => SettingsPage(
          store: _store,
          onLogout: () => _handleLogout(context),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          final isDesktop =
              MediaQuery.of(context).size.width >= AppConstants.desktopBreakpoint;

          final sidebar = AdminSidebar(
            selectedRoute: _selectedRoute,
            onSelectRoute: (r) => _navigateTo(r),
            activeAlertCount: _store.activeAlertsCount,
            pendingVerificationCount: _store.pendingVerificationCount,
            isDrawer: !isDesktop,
          );

          return Scaffold(
            key: _scaffoldKey,
            drawer: isDesktop ? null : Drawer(child: sidebar),
            body: Row(
              children: [
                if (isDesktop) sidebar,
                Expanded(
                  child: Column(
                    children: [
                      TopNavigationBar(
                        pageTitle: _selectedRoute.title,
                        panchayatName: _store.panchayatName,
                        adminName: _store.adminName,
                        activeAlertCount: _store.activeAlertsCount,
                        showMenuButton: !isDesktop,
                        onOpenDrawer: () =>
                            _scaffoldKey.currentState?.openDrawer(),
                        onSearchSubmitted: _handleQuickSearch,
                        onOpenAlerts: () => _navigateTo(AppRoute.alerts),
                        onOpenSettings: () => _navigateTo(AppRoute.settings),
                        onLogout: () => _handleLogout(context),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppConstants.pagePadding),
                          child: _buildActivePage(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
