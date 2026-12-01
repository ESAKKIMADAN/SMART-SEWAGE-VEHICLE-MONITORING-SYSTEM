import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';
import '../disposal_photo/disposal_photo_page.dart';
import '../live_gps/live_gps_page.dart';
import '../navigation/navigation_page.dart';
import '../stoppage_report/stoppage_report_page.dart';
import '../trip_completion/trip_completion_page.dart';
import '../vehicle/vehicle_trip_page.dart';

/// Main 5-tab driver shell with Chengalpattu Government header & Tamil/English toggle.
class DriverHomeShell extends StatefulWidget {
  const DriverHomeShell({super.key, required this.store});

  final DriverStore store;

  @override
  State<DriverHomeShell> createState() => _DriverHomeShellState();
}

class _DriverHomeShellState extends State<DriverHomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          store.vehicle?.registrationNumber ?? s.appShortTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: store.isBusy ? null : store.refreshData,
            icon: const Icon(Icons.refresh),
          ),
          LanguageToggleButton(store: store),
          IconButton(
            tooltip: 'Logout',
            onPressed: store.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          GovernmentBanner(strings: s),
          SyncStatusBanner(store: store),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                VehicleTripPage(store: store),
                NavigationPage(store: store),
                LiveGpsPage(store: store),
                DisposalPhotoPage(store: store),
                _CompleteAndReportTab(store: store),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.local_shipping),
            label: s.tabTrip,
          ),
          NavigationDestination(
            icon: const Icon(Icons.directions),
            label: s.tabMap,
          ),
          NavigationDestination(
            icon: const Icon(Icons.gps_fixed),
            label: s.tabGps,
          ),
          NavigationDestination(
            icon: const Icon(Icons.camera_alt),
            label: s.tabPhoto,
          ),
          NavigationDestination(
            icon: const Icon(Icons.fact_check),
            label: s.tabReport,
          ),
        ],
      ),
    );
  }
}

class _CompleteAndReportTab extends StatelessWidget {
  const _CompleteAndReportTab({required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(icon: const Icon(Icons.task_alt), text: s.tripSteps),
              Tab(
                icon: const Icon(Icons.report_problem),
                text: s.reportProblemTitle,
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                TripCompletionPage(store: store),
                StoppageReportPage(store: store),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
