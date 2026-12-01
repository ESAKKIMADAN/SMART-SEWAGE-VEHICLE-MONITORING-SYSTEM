import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/store.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.store, required this.onNavigate});
  final SuperAdminStore store;
  final ValueChanged<Section> onNavigate;

  @override
  Widget build(BuildContext context) {
    final urgent = store.alerts.where((a) => !a.isResolved).take(5).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const PageHeader(title: 'Overview', subtitle: 'All Panchayats at a glance'),
      CardGrid(children: [
        StatCard(
          label: 'Active Panchayats',
          value: '${store.activePanchayats} / ${store.panchayats.length}',
          icon: Icons.account_balance_outlined,
          onTap: () => onNavigate(Section.panchayats),
        ),
        StatCard(
          label: 'Total Vehicles',
          value: '${store.vehicles.length}',
          icon: Icons.local_shipping_outlined,
          tone: Tone.slate,
          onTap: () => onNavigate(Section.vehicles),
        ),
        StatCard(
          label: 'Vehicles on Trip',
          value: '${store.vehiclesOnTrip}',
          icon: Icons.my_location_outlined,
          tone: Tone.green,
          onTap: () => onNavigate(Section.liveGps),
        ),
        StatCard(
          label: 'Trips Today',
          value: '${store.tripsToday}',
          icon: Icons.route_outlined,
          onTap: () => onNavigate(Section.trips),
        ),
        StatCard(
          label: 'Open Alerts (${store.criticalOpenAlerts} critical)',
          value: '${store.openAlerts}',
          icon: Icons.notifications_active_outlined,
          tone: store.criticalOpenAlerts > 0 ? Tone.red : Tone.orange,
          onTap: () => onNavigate(Section.alerts),
        ),
        StatCard(
          label: 'Disposal Photos Awaiting Check',
          value: '${store.pendingPhotoChecks}',
          icon: Icons.photo_camera_outlined,
          tone: Tone.orange,
          onTap: () => onNavigate(Section.trips),
        ),
      ]),
      const SizedBox(height: 24),
      LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 900;
        final alertsCard = _AlertsCard(store: store, alerts: urgent, onMore: () => onNavigate(Section.alerts));
        final overview = _OverviewCard(store: store);
        if (!wide) {
          return Column(children: [alertsCard, const SizedBox(height: 16), overview]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: alertsCard),
          const SizedBox(width: 16),
          Expanded(child: overview),
        ]);
      }),
    ]);
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({required this.store, required this.alerts, required this.onMore});
  final SuperAdminStore store;
  final List<AlertItem> alerts;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(
                child: Text('Latest open alerts',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              TextButton(onPressed: onMore, child: const Text('View all')),
            ]),
            if (alerts.isEmpty) const EmptyState('No open alerts. All clear.', icon: Icons.check_circle_outline),
            for (final a in alerts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${a.type.label} · ${a.vehicleNumber}'),
                subtitle: Text('${store.panchayatName(a.panchayatId)} · ${timeAgo(a.createdAt)}'),
                trailing: StatusBadge(a.severity.label, severityTone(a.severity)),
              ),
          ]),
        ),
      );
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.store});
  final SuperAdminStore store;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Panchayat overview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (store.panchayats.isEmpty) const EmptyState('No Panchayats yet.'),
            for (final p in store.panchayats)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p.name),
                subtitle: Text(
                  '${store.vehicles.where((v) => v.panchayatId == p.id).length} vehicles · '
                  '${store.vehicles.where((v) => v.panchayatId == p.id && v.status == VehicleStatus.onTrip).length} on trip · '
                  '${store.alerts.where((a) => a.panchayatId == p.id && !a.isResolved).length} open alerts',
                  style: const TextStyle(color: AppTheme.slate),
                ),
                trailing: StatusBadge(
                  p.status.label,
                  p.status == PanchayatStatus.active ? Tone.green : Tone.red,
                ),
              ),
          ]),
        ),
      );
}
