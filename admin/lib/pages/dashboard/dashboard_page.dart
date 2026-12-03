import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';

/// Main Panchayat Admin Dashboard with KPIs, status overview, chart, and quick actions.
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.store,
    required this.onNavigate,
  });

  final PanchayatAdminStore store;
  final ValueChanged<AppRoute> onNavigate;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _showWeeklyChart = false;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final vehicles = store.vehicles;
    final availableCount =
        vehicles.where((v) => v.status == VehicleStatus.available).length;
    final onTripCount = vehicles
        .where((v) =>
            v.status == VehicleStatus.onTrip ||
            v.status == VehicleStatus.assigned)
        .length;
    final maintenanceCount =
        vehicles.where((v) => v.status == VehicleStatus.maintenance).length;
    final inactiveCount =
        vehicles.where((v) => v.status == VehicleStatus.inactive).length;

    final recentTrips = store.trips.take(6).toList();
    final recentAlerts = store.alerts.where((a) => !a.isResolved).take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sample data notice banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.infoBlueBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.25)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: AppTheme.infoBlue),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppConstants.demoBannerText,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.infoBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 8 KPI Summary Cards
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 1100
                ? 4
                : (width >= 680 ? 2 : 1);
            return GridView.count(
              crossAxisCount: crossAxisCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: crossAxisCount == 1 ? 3.5 : 2.35,
              children: [
                StatCard(
                  title: 'Total Vehicles',
                  value: '${store.totalVehiclesCount}',
                  icon: Icons.local_shipping_outlined,
                  accentColor: AppTheme.primaryBlue,
                  subtitle: 'Sample fleet (expandable)',
                  onTap: () => widget.onNavigate(AppRoute.vehicles),
                ),
                StatCard(
                  title: 'Active Vehicles',
                  value: '${store.activeVehiclesCount}',
                  icon: Icons.directions_run_outlined,
                  accentColor: AppTheme.warningOrange,
                  subtitle: 'Assigned or on trip',
                  onTap: () => widget.onNavigate(AppRoute.liveMonitoring),
                ),
                StatCard(
                  title: 'Available Vehicles',
                  value: '${store.availableVehiclesCount}',
                  icon: Icons.check_circle_outline,
                  accentColor: AppTheme.successGreen,
                  subtitle: 'Ready for dispatch',
                  onTap: () => widget.onNavigate(AppRoute.tripAssignment),
                ),
                StatCard(
                  title: 'Total Drivers',
                  value: '${store.totalDriversCount}',
                  icon: Icons.badge_outlined,
                  accentColor: AppTheme.infoBlue,
                  subtitle: 'Registered operators',
                  onTap: () => widget.onNavigate(AppRoute.drivers),
                ),
                StatCard(
                  title: 'Ongoing Trips',
                  value: '${store.ongoingTripsCount}',
                  icon: Icons.route_outlined,
                  accentColor: AppTheme.warningOrange,
                  subtitle: 'In-progress collections',
                  onTap: () => widget.onNavigate(AppRoute.tripAssignment),
                ),
                StatCard(
                  title: 'Completed Trips',
                  value: '${store.completedTripsCount}',
                  icon: Icons.task_alt_outlined,
                  accentColor: AppTheme.successGreen,
                  subtitle: 'Sample historical total',
                  onTap: () => widget.onNavigate(AppRoute.tripHistory),
                ),
                StatCard(
                  title: 'Pending Disposal Verification',
                  value: '${store.pendingVerificationCount}',
                  icon: Icons.verified_outlined,
                  accentColor: AppTheme.warningOrange,
                  subtitle: 'Awaiting photo review',
                  onTap: () => widget.onNavigate(AppRoute.disposalVerification),
                ),
                StatCard(
                  title: 'Active Alerts',
                  value: '${store.activeAlertsCount}',
                  icon: Icons.notifications_active_outlined,
                  accentColor: AppTheme.criticalRed,
                  subtitle: 'Unresolved incidents',
                  onTap: () => widget.onNavigate(AppRoute.alerts),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // Quick Actions
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.contentSectionBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Quick Actions:',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppTheme.textPrimary,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => widget.onNavigate(AppRoute.vehicles),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Vehicle'),
              ),
              ElevatedButton.icon(
                onPressed: () => widget.onNavigate(AppRoute.drivers),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add Driver'),
              ),
              ElevatedButton.icon(
                onPressed: () => widget.onNavigate(AppRoute.disposalLocations),
                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                label: const Text('Add Disposal Point'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onNavigate(AppRoute.tripAssignment),
                icon: const Icon(Icons.assignment_add, size: 18),
                label: const Text('Assign Trip'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Vehicle Status Overview + Trip Statistics Chart
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 960;
            final overviewCard = _VehicleOverviewCard(
              total: vehicles.length,
              available: availableCount,
              onTrip: onTripCount,
              maintenance: maintenanceCount,
              inactive: inactiveCount,
            );
            final chartCard = _TripStatisticsCard(
              showWeekly: _showWeeklyChart,
              onToggle: (weekly) => setState(() => _showWeeklyChart = weekly),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: overviewCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 7, child: chartCard),
                ],
              );
            }
            return Column(
              children: [
                overviewCard,
                const SizedBox(height: 16),
                chartCard,
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // Recent Trip Activities + Recent Alerts
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 1020;
            final tripsWidget = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent Trip Activities (Sample Data)',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: () => widget.onNavigate(AppRoute.tripHistory),
                      child: const Text('View All'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DataTableWidget(
                  columns: const [
                    DataColumn(label: Text('Trip ID')),
                    DataColumn(label: Text('Vehicle')),
                    DataColumn(label: Text('Driver')),
                    DataColumn(label: Text('Collection')),
                    DataColumn(label: Text('Disposal')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: recentTrips
                      .map(
                        (t) => DataRow(cells: [
                          DataCell(Text(t.tripCode,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600))),
                          DataCell(Text(t.vehicleNumber)),
                          DataCell(Text(t.driverName)),
                          DataCell(Text(t.collectionLocation)),
                          DataCell(Text(t.disposalLocationName)),
                          DataCell(StatusBadge(
                            label: t.status.label,
                            tone: AppFormatters.tripStatusTone(t.status),
                          )),
                        ]),
                      )
                      .toList(),
                ),
              ],
            );

            final alertsWidget = Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.mainBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Alerts',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onNavigate(AppRoute.alerts),
                        child: const Text('Manage'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (recentAlerts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('No active alerts.')),
                    )
                  else
                    ...recentAlerts.map(
                      (a) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.contentSectionBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    a.type.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                StatusBadge(
                                  label: a.severity.label,
                                  tone: AppFormatters.alertSeverityTone(
                                      a.severity),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${a.vehicleNumber} • ${a.driverName}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              a.message,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: tripsWidget),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: alertsWidget),
                ],
              );
            }
            return Column(
              children: [
                tripsWidget,
                const SizedBox(height: 16),
                alertsWidget,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _VehicleOverviewCard extends StatelessWidget {
  const _VehicleOverviewCard({
    required this.total,
    required this.available,
    required this.onTrip,
    required this.maintenance,
    required this.inactive,
  });

  final int total;
  final int available;
  final int onTrip;
  final int maintenance;
  final int inactive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.mainBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vehicle Status Overview',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Fleet distribution across $total registered vehicles (sample)',
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          _StatusProgressRow(
            label: 'Available',
            count: available,
            total: total,
            color: AppTheme.successGreen,
          ),
          _StatusProgressRow(
            label: 'On Trip / Assigned',
            count: onTrip,
            total: total,
            color: AppTheme.warningOrange,
          ),
          _StatusProgressRow(
            label: 'Under Maintenance',
            count: maintenance,
            total: total,
            color: AppTheme.criticalRed,
          ),
          _StatusProgressRow(
            label: 'Inactive',
            count: inactive,
            total: total,
            color: AppTheme.neutralSlate,
          ),
        ],
      ),
    );
  }
}

class _StatusProgressRow extends StatelessWidget {
  const _StatusProgressRow({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  final String label;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500)),
              Text(
                '$count (${(ratio * 100).round()}%)',
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppTheme.contentSectionBg,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripStatisticsCard extends StatelessWidget {
  const _TripStatisticsCard({
    required this.showWeekly,
    required this.onToggle,
  });

  final bool showWeekly;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final data = showWeekly
        ? const [
            ('Wk 1', 112),
            ('Wk 2', 128),
            ('Wk 3', 119),
            ('Wk 4', 142),
          ]
        : const [
            ('Mon', 18),
            ('Tue', 22),
            ('Wed', 19),
            ('Thu', 25),
            ('Fri', 24),
            ('Sat', 20),
            ('Sun', 14),
          ];
    final maxVal = data.fold<int>(1, (m, e) => e.$2 > m ? e.$2 : m);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.mainBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trip Statistics (Sample Data)',
                      style:
                          TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Completed sewage collection & disposal trips',
                      style:
                          TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Daily')),
                    ButtonSegment(value: true, label: Text('Weekly')),
                  ],
                  selected: {showWeekly},
                  onSelectionChanged: (set) => onToggle(set.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.map((item) {
                final heightFactor = item.$2 / maxVal;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${item.$2}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Flexible(
                          child: FractionallySizedBox(
                            heightFactor: heightFactor.clamp(0.15, 1.0),
                            child: Container(
                              width: 28,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
