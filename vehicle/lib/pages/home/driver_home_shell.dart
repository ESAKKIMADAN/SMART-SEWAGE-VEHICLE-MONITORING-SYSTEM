import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';
import '../navigation/navigation_page.dart';
import '../vehicle/vehicle_trip_page.dart';
import 'account_page.dart';

/// Clean 3-tab shell for Developer 2: Trip, Map, History & Account.
class DriverHomeShell extends StatefulWidget {
  const DriverHomeShell({super.key, required this.store});

  final DriverStore store;

  @override
  State<DriverHomeShell> createState() => _DriverHomeShellState();
}

class _DriverHomeShellState extends State<DriverHomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final pages = [
      VehicleTripPage(store: store),
      NavigationPage(store: store),
      AccountPage(store: store),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/tn_logo.png', height: 28, width: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                store.vehicle?.registrationNumber ?? 'Driver App',
                overflow: TextOverflow.ellipsis,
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
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping),
            label: 'Trip',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
