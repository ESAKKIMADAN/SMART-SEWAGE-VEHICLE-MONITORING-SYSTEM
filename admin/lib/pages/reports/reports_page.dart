import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/stat_card.dart';

enum ReportCategory {
  dailyTrips('Daily Trip Report'),
  weeklyTrips('Weekly Trip Report'),
  monthlyTrips('Monthly Trip Report'),
  vehicleUtilisation('Vehicle Utilisation Report'),
  driverActivity('Driver Activity Report'),
  disposalVerification('Disposal Verification Report'),
  alertSummary('Alert Summary');

  const ReportCategory(this.label);
  final String label;
}

/// Reporting dashboard with date range filters and CSV export preview.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  ReportCategory _selectedReport = ReportCategory.dailyTrips;
  DateTime _fromDate = DateTime(2026, 11, 1);
  DateTime _toDate = DateTime(2026, 11, 30);

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final tripsInRange = store.trips.where((t) {
      return !t.scheduledAt.isBefore(_fromDate) &&
          !t.scheduledAt.isAfter(_toDate.add(const Duration(days: 1)));
    }).toList();

    final completed =
        tripsInRange.where((t) => t.status == TripStatus.completed).length;
    final verified = tripsInRange
        .where((t) =>
            t.verificationStatus == DisposalVerificationStatus.approved)
        .length;
    final activeVehicles = store.vehicles
        .where((v) =>
            v.status == VehicleStatus.onTrip ||
            v.status == VehicleStatus.assigned)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.contentSectionBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: DropdownButtonFormField<ReportCategory>(
                      initialValue: _selectedReport,
                      decoration:
                          const InputDecoration(labelText: 'Report Type'),
                      items: ReportCategory.values
                          .map((r) =>
                              DropdownMenuItem(value: r, child: Text(r.label)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedReport = v);
                      },
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _fromDate,
                        firstDate: DateTime(2025),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => _fromDate = picked);
                    },
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text('From: ${AppFormatters.formatDate(_fromDate)}'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _toDate,
                        firstDate: DateTime(2025),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => _toDate = picked);
                    },
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text('To: ${AppFormatters.formatDate(_toDate)}'),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showExportDialog(context, tripsInRange),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Export CSV'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900 ? 4 : 2;
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 2.3,
              children: [
                StatCard(
                  title: 'Trips in Range',
                  value: '${tripsInRange.length}',
                  icon: Icons.route_outlined,
                  accentColor: AppTheme.primaryBlue,
                ),
                StatCard(
                  title: 'Completed Trips',
                  value: '$completed',
                  icon: Icons.task_alt_outlined,
                  accentColor: AppTheme.successGreen,
                ),
                StatCard(
                  title: 'Verified Disposals',
                  value: '$verified',
                  icon: Icons.verified_outlined,
                  accentColor: AppTheme.infoBlue,
                ),
                StatCard(
                  title: 'Active Fleet Now',
                  value: '$activeVehicles / ${store.totalVehiclesCount}',
                  icon: Icons.local_shipping_outlined,
                  accentColor: AppTheme.warningOrange,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.mainBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_selectedReport.label} (Sample Data)',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Period: ${AppFormatters.formatDate(_fromDate)} to ${AppFormatters.formatDate(_toDate)}',
                style: const TextStyle(
                    fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              const Divider(height: 24),
              ..._buildReportLines(tripsInRange).map(
                (line) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(line.$1,
                            style:
                                const TextStyle(fontWeight: FontWeight.w500)),
                      ),
                      Text(line.$2,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<(String, String)> _buildReportLines(List<TripModel> tripsInRange) {
    final store = widget.store;
    switch (_selectedReport) {
      case ReportCategory.dailyTrips:
      case ReportCategory.weeklyTrips:
      case ReportCategory.monthlyTrips:
        return [
          ('Total Scheduled Trips', '${tripsInRange.length}'),
          (
            'Ongoing Trips',
            '${tripsInRange.where((t) => t.status.isOngoing).length}'
          ),
          (
            'Completed Trips',
            '${tripsInRange.where((t) => t.status == TripStatus.completed).length}'
          ),
          (
            'Cancelled Trips',
            '${tripsInRange.where((t) => t.status == TripStatus.cancelled).length}'
          ),
        ];
      case ReportCategory.vehicleUtilisation:
        return VehicleStatus.values
            .map((s) => (
                  'Vehicles — ${s.label}',
                  '${store.vehicles.where((v) => v.status == s).length}'
                ))
            .toList();
      case ReportCategory.driverActivity:
        return store.drivers
            .take(8)
            .map((d) => (
                  d.name,
                  '${store.tripsForDriver(d.id).length} trip(s) • ${d.employmentStatus.label}'
                ))
            .toList();
      case ReportCategory.disposalVerification:
        return DisposalVerificationStatus.values
            .map((s) => (
                  'Verification — ${s.label}',
                  '${tripsInRange.where((t) => t.hasDisposalPhoto && t.verificationStatus == s).length}'
                ))
            .toList();
      case ReportCategory.alertSummary:
        return [
          ('Total Alerts', '${store.alerts.length}'),
          ('Active Unresolved', '${store.activeAlertsCount}'),
          (
            'Resolved',
            '${store.alerts.where((a) => a.isResolved).length}'
          ),
        ];
    }
  }

  void _showExportDialog(BuildContext context, List<TripModel> tripsInRange) {
    final buffer = StringBuffer(
        'TripCode,Vehicle,Driver,Collection,Disposal,Status,Verification\n');
    for (final t in tripsInRange) {
      buffer.writeln(
          '${t.tripCode},${t.vehicleNumber},${t.driverName},"${t.collectionLocation}","${t.disposalLocationName}",${t.status.label},${t.verificationStatus.label}');
    }
    final csv = buffer.toString();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('CSV Export Preview — ${_selectedReport.label}'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csv));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('CSV copied to clipboard.')),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy CSV'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
