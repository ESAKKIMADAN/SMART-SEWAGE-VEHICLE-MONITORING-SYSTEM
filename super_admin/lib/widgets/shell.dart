import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../pages/alerts/alerts_page.dart';
import '../pages/dashboard/dashboard_page.dart';
import '../pages/live_gps/live_gps_page.dart';
import '../pages/panchayats/panchayats_page.dart';
import '../pages/reports/reports_page.dart';
import '../pages/trips/trips_page.dart';
import '../pages/vehicles/vehicles_page.dart';
import '../services/store.dart';
import 'common.dart';

enum Section {
  dashboard('Dashboard', Icons.dashboard_outlined),
  panchayats('Panchayats', Icons.account_balance_outlined),
  vehicles('Vehicles', Icons.local_shipping_outlined),
  liveGps('Live GPS', Icons.my_location_outlined),
  trips('Trips', Icons.route_outlined),
  alerts('Alerts', Icons.notifications_active_outlined),
  reports('Reports', Icons.bar_chart_outlined);

  const Section(this.label, this.icon);
  final String label;
  final IconData icon;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store, required this.onSignOut});
  final SuperAdminStore store;
  final VoidCallback onSignOut;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  Section _section = Section.dashboard;

  void _go(Section s) => setState(() => _section = s);

  Widget _page(Section s) {
    final store = widget.store;
    return switch (s) {
      Section.dashboard => DashboardPage(store: store, onNavigate: _go),
      Section.panchayats => PanchayatsPage(store: store),
      Section.vehicles => VehiclesPage(store: store),
      Section.liveGps => LiveGpsPage(store: store),
      Section.trips => TripsPage(store: store),
      Section.alerts => AlertsPage(store: store),
      Section.reports => ReportsPage(store: store),
    };
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppConfig.desktopBreakpoint;
    final store = widget.store;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final nav = _Sidebar(
          selected: _section,
          alertCount: store.openAlerts,
          onSelect: (s) {
            _go(s);
            if (!wide) Navigator.of(context).maybePop(); // close drawer
          },
        );
        return Scaffold(
        drawer: wide ? null : Drawer(backgroundColor: Colors.white, child: nav),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: const Border(bottom: BorderSide(color: AppTheme.border)),
          title: Text(_section.label, style: const TextStyle(fontWeight: FontWeight.w700)),
          actions: [
            if (store.lastUpdated != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text('Updated ${two(store.lastUpdated!.hour)}:${two(store.lastUpdated!.minute)}',
                      style: const TextStyle(color: AppTheme.slate, fontSize: 12)),
                ),
              ),
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: store.loading ? null : () => store.refresh(),
            ),
            if (wide)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(store.repo.userLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout), onPressed: widget.onSignOut),
            const SizedBox(width: 8),
          ],
        ),
        body: Row(children: [
          if (wide)
            SizedBox(
              width: 240,
              child: Material(
                color: Colors.white,
                shape: const Border(
                  right: BorderSide(color: AppTheme.border),
                ),
                child: nav,
              ),
            ),
          Expanded(child: _body(store)),
        ]),
        );
      },
    );
  }

  Widget _body(SuperAdminStore store) {
    if (store.lastUpdated == null) {
      if (store.error != null) {
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 40, color: AppTheme.red),
            const SizedBox(height: 8),
            Text(store.error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => store.refresh(), child: const Text('Try again')),
          ]),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    return Column(children: [
      if (store.repo.isDemo)
        Container(
          width: double.infinity,
          color: AppTheme.orangeBg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: const Text('DEMO MODE – sample data, not connected to Supabase.',
              style: TextStyle(color: AppTheme.orange, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      if (store.error != null)
        Container(
          width: double.infinity,
          color: AppTheme.redBg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Text(store.error!, style: const TextStyle(color: AppTheme.red, fontSize: 12)),
        ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _page(_section),
        ),
      ),
    ]);
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selected, required this.onSelect, required this.alertCount});
  final Section selected;
  final ValueChanged<Section> onSelect;
  final int alertCount;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppTheme.lightGreenCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.lightGreenBorder),
                ),
                child: Image.asset(
                  'assets/images/tn_logo.png',
                  package: 'super_admin',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.account_balance_outlined,
                    color: AppTheme.logoGreen,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('SSVMS',
                      style: TextStyle(
                        color: AppTheme.blackText,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      )),
                  SizedBox(height: 2),
                  Text('COLLECTOR OFFICE',
                      style: TextStyle(
                        color: AppTheme.logoGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      )),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          for (final s in Section.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: ListTile(
                dense: true,
                selected: s == selected,
                selectedTileColor: AppTheme.lightGreenCard,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: s == selected
                      ? const BorderSide(color: AppTheme.lightGreenBorder)
                      : BorderSide.none,
                ),
                leading: Icon(
                  s.icon,
                  color: s == selected ? AppTheme.logoGreen : AppTheme.subtleLabel,
                ),
                title: Text(
                  s.label,
                  style: TextStyle(
                    color: s == selected ? AppTheme.blackText : AppTheme.subtleLabel,
                    fontWeight: s == selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: s == Section.alerts && alertCount > 0
                    ? CircleAvatar(
                        radius: 11,
                        backgroundColor: AppTheme.red,
                        child: Text('$alertCount',
                            style: const TextStyle(color: Colors.white, fontSize: 11)),
                      )
                    : null,
                onTap: () => onSelect(s),
              ),
            ),
        ]),
      );
}
