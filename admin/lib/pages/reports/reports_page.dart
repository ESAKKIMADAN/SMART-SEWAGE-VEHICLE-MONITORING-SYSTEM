import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/file_export.dart';
import '../../core/utils/formatters.dart';
import '../../models/payment_model.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/stat_card.dart';

enum ReportCategory {
  dailyTrips('Daily Trip Report'),
  weeklyTrips('Weekly Trip Report'),
  monthlyTrips('Monthly Trip Report'),
  paymentSummary('Trip & Payment Report'),
  alertSummary('Alert Summary');

  const ReportCategory(this.label);
  final String label;
}

/// Filtered trip and payment reports with Excel-compatible CSV downloads.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  ReportCategory _selectedReport = ReportCategory.dailyTrips;
  late DateTime _fromDate;
  late DateTime _toDate;
  String? _vehicleNumber;
  String? _disposalLocationId;

  @override
  void initState() {
    super.initState();
    _toDate = DateTime.now();
    _fromDate = _toDate.subtract(const Duration(days: 30));
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final tripsInRange = store.trips.where((trip) {
      return !trip.scheduledAt.isBefore(_startOfDay(_fromDate)) &&
          !trip.scheduledAt.isAfter(_endOfDay(_toDate)) &&
          (_vehicleNumber == null || trip.vehicleNumber == _vehicleNumber) &&
          (_disposalLocationId == null ||
              trip.disposalLocationId == _disposalLocationId);
    }).toList();
    final tripIds = tripsInRange.map((trip) => trip.id).toSet();
    final paymentsInRange = store.payments
        .where(
          (payment) =>
              tripIds.contains(payment.tripId) &&
              !payment.createdAt.isBefore(_startOfDay(_fromDate)) &&
              !payment.createdAt.isAfter(_endOfDay(_toDate)),
        )
        .toList();

    final completed = tripsInRange
        .where((t) => t.status == TripStatus.completed)
        .length;
    final activeVehicles = store.vehicles
        .where(
          (v) =>
              v.status == VehicleStatus.onTrip ||
              v.status == VehicleStatus.assigned,
        )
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
                      decoration: const InputDecoration(
                        labelText: 'Report Type',
                      ),
                      items: ReportCategory.values
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(r.label),
                            ),
                          )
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
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String?>(
                      initialValue: _vehicleNumber,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Vehicle'),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('All vehicles'),
                        ),
                        ...store.vehicles.map(
                          (vehicle) => DropdownMenuItem(
                            value: vehicle.registrationNumber,
                            child: Text(
                              vehicle.registrationNumber,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _vehicleNumber = value),
                    ),
                  ),
                  SizedBox(
                    width: 240,
                    child: DropdownButtonFormField<String?>(
                      initialValue: _disposalLocationId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'FSTP'),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('All FSTPs'),
                        ),
                        ...store.disposalLocations.map(
                          (location) => DropdownMenuItem(
                            value: location.id,
                            child: Text(
                              location.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _disposalLocationId = value),
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _export(tripsInRange, paymentsInRange),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Download Excel-compatible CSV'),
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
                  title: 'Active Fleet Now',
                  value: '$activeVehicles / ${store.totalVehiclesCount}',
                  icon: Icons.local_shipping_outlined,
                  accentColor: AppTheme.warningOrange,
                ),
                StatCard(
                  title: 'Payments in Range',
                  value: '${paymentsInRange.length}',
                  icon: Icons.payments_outlined,
                  accentColor: AppTheme.infoBlue,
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
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Period: ${AppFormatters.formatDate(_fromDate)} to ${AppFormatters.formatDate(_toDate)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Divider(height: 24),
              ..._buildReportLines(tripsInRange, paymentsInRange).map(
                (line) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          line.$1,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        line.$2,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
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

  List<(String, String)> _buildReportLines(
    List<TripModel> tripsInRange,
    List<PaymentModel> paymentsInRange,
  ) {
    final store = widget.store;
    switch (_selectedReport) {
      case ReportCategory.dailyTrips:
      case ReportCategory.weeklyTrips:
      case ReportCategory.monthlyTrips:
        return [
          ('Total Scheduled Trips', '${tripsInRange.length}'),
          (
            'Ongoing Trips',
            '${tripsInRange.where((t) => t.status.isOngoing).length}',
          ),
          (
            'Completed Trips',
            '${tripsInRange.where((t) => t.status == TripStatus.completed).length}',
          ),
          (
            'Cancelled Trips',
            '${tripsInRange.where((t) => t.status == TripStatus.cancelled).length}',
          ),
        ];
      case ReportCategory.paymentSummary:
        return [
          ('Trips in report', '${tripsInRange.length}'),
          ('Payments in report', '${paymentsInRange.length}'),
          (
            'Paid amount',
            'Rs. ${paymentsInRange.where((payment) => payment.status == PaymentStatus.paid).fold<double>(0, (total, payment) => total + payment.amount).toStringAsFixed(0)}',
          ),
          (
            'Pending / failed amount',
            'Rs. ${paymentsInRange.where((payment) => payment.status != PaymentStatus.paid).fold<double>(0, (total, payment) => total + payment.amount).toStringAsFixed(0)}',
          ),
        ];
      case ReportCategory.alertSummary:
        return [
          ('Total Alerts', '${store.alerts.length}'),
          ('Active Unresolved', '${store.activeAlertsCount}'),
          ('Resolved', '${store.alerts.where((a) => a.isResolved).length}'),
        ];
    }
  }

  void _export(List<TripModel> trips, List<PaymentModel> payments) {
    final rows = <List<String>>[
      [
        'Record Type',
        'Trip ID',
        'Vehicle',
        'Driver',
        'FSTP',
        'Status',
        'Amount',
        'Method',
        'Reference / Receipt',
        'Time',
      ],
      ...trips.map(
        (trip) => [
          'Trip',
          trip.tripCode,
          trip.vehicleNumber,
          trip.driverName,
          trip.disposalLocationName,
          trip.status.label,
          '',
          '',
          '',
          trip.scheduledAt.toIso8601String(),
        ],
      ),
      ...payments.map(
        (payment) => [
          'Payment',
          payment.tripCode,
          payment.vehicleNumber,
          '',
          payment.disposalLocationName,
          payment.status.label,
          payment.amount.toStringAsFixed(2),
          payment.method.label,
          payment.referenceNumber,
          payment.createdAt.toIso8601String(),
        ],
      ),
    ];
    final csv = rows.map((row) => row.map(_escapeCsv).join(',')).join('\r\n');
    downloadCsv('trips-and-payments-report.csv', csv);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Report CSV downloaded.')));
  }

  String _escapeCsv(String value) => '"${value.replaceAll('"', '""')}"';

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
}
