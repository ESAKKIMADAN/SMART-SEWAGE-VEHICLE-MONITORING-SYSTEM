import 'package:flutter/material.dart';

import '../../core/fstp_config.dart';
import '../../services/fstp_store.dart';
import '../../widgets/fstp_widgets.dart';
import '../account/account_page.dart';
import '../dashboard/fstp_dashboard_page.dart';
import '../intake/incoming_vehicles_page.dart';
import '../logs/treatment_logs_page.dart';

/// Signed-in shell: Gate / Visits / History / Account.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final FstpStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Gate', 'Visits', 'History', 'Account'];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!store.isSignedIn) return const SizedBox.shrink();
        final open = store.openVisits.length;

        final pages = <Widget>[
          FstpDashboardPage(store: store),
          IncomingVehiclesPage(store: store),
          TreatmentLogsPage(store: store),
          AccountPage(store: store),
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 14,
            title: Row(
              children: [
                const FstpLogo(size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_titles[_index],
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      Text(
                        store.site!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (store.isDemo)
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Center(
                    child: StatusPill(label: 'DEMO', tone: PillTone.warning),
                  ),
                ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: () => store.refreshAll(),
                icon: store.loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
          body: IndexedStack(index: _index, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.qr_code_scanner_outlined),
                selectedIcon: Icon(Icons.qr_code_scanner),
                label: 'Gate',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: open > 0,
                  label: Text('$open'),
                  child: const Icon(Icons.local_shipping_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: open > 0,
                  label: Text('$open'),
                  child: const Icon(Icons.local_shipping),
                ),
                label: 'Visits',
              ),
              const NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'History',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Account',
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Splash while the saved session is being restored.
class FstpSplash extends StatelessWidget {
  const FstpSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FstpLogo(size: 64),
            SizedBox(height: 18),
            Text(FstpConfig.appName,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            SizedBox(height: 16),
            SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.6)),
          ],
        ),
      ),
    );
  }
}
