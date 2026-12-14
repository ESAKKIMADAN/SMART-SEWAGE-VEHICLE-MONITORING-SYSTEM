import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';
import '../navigation/navigation_page.dart';
import '../trip_completion/trip_completion_page.dart';
import '../vehicle/vehicle_trip_page.dart';
import 'account_page.dart';

/// Main 4-tab guided driver shell:
/// 1) Works (Scheduled trips + Start)
/// 2) Map (Route + Work Done + Reached Release Place + Live Photo + ML Check + Finish)
/// 3) Old Logs (Completed trips + alerts)
/// 4) Account (Vehicle, Owner phone/gmail, Current Driver)
class DriverHomeShell extends StatefulWidget {
  const DriverHomeShell({super.key, required this.store});

  final DriverStore store;

  @override
  State<DriverHomeShell> createState() => _DriverHomeShellState();
}

class _DriverHomeShellState extends State<DriverHomeShell> {
  int _selectedIndex = 0;

  void _openTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/tn_logo.png',
              height: 28,
              width: 28,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                store.vehicle?.registrationNumber ?? s.appShortTitle,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: store.isBusy ? null : store.refreshData,
            icon: const Icon(Icons.refresh),
          ),
          LanguageToggleButton(store: store),
        ],
      ),
      body: Column(
        children: [
          SyncStatusBanner(store: store),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                VehicleTripPage(
                  store: store,
                  onOpenMap: () => _openTab(1),
                ),
                NavigationPage(
                  store: store,
                  onTripFinished: () => _openTab(2),
                ),
                TripCompletionPage(store: store),
                AccountPage(store: store),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _openTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.assignment),
            label: s.tabWorks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.map),
            label: s.tabMap,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history),
            label: s.tabLogs,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person),
            label: s.tabAccount,
          ),
        ],
      ),
    );
  }
}
