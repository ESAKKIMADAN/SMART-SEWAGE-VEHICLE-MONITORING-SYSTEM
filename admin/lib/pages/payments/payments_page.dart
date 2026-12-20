import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/file_export.dart';
import '../../core/utils/formatters.dart';
import '../../models/payment_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';

enum PaymentPeriod {
  thisMonth,
  lastMonth,
  lastThreeMonths,
  lastSixMonths,
  thisYear,
  custom,
}

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  final _searchController = TextEditingController();
  late DateTime _fromDate;
  late DateTime _toDate;
  String? _vehicleNumber;
  String? _ownerId;
  String? _disposalLocationId;
  PaymentStatus? _status;
  PaymentMethod? _method;
  PaymentPeriod _period = PaymentPeriod.custom;

  @override
  void initState() {
    super.initState();
    _toDate = DateTime.now();
    _fromDate = _toDate.subtract(const Duration(days: 30));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.payments.where((payment) {
      final date = payment.createdAt;
      final matchesDate =
          !date.isBefore(_startOfDay(_fromDate)) &&
          date.isBefore(_startOfDay(_toDate).add(const Duration(days: 1)));
      final vehicle = widget.store.vehicles
          .where((item) => item.registrationNumber == payment.vehicleNumber)
          .firstOrNull;
      final matchesOwner = _ownerId == null || vehicle?.ownerId == _ownerId;
      final matchesQuery =
          query.isEmpty ||
          payment.tripCode.toLowerCase().contains(query) ||
          payment.id.toLowerCase().contains(query) ||
          payment.vehicleNumber.toLowerCase().contains(query) ||
          payment.referenceNumber.toLowerCase().contains(query);
      return matchesDate &&
          (_vehicleNumber == null || payment.vehicleNumber == _vehicleNumber) &&
          matchesOwner &&
          (_disposalLocationId == null ||
              payment.disposalLocationId == _disposalLocationId) &&
          (_status == null || payment.status == _status) &&
          (_method == null || payment.method == _method) &&
          matchesQuery;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _demoNotice(),
        const SizedBox(height: 16),
        _filters(context),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000
                ? 3
                : constraints.maxWidth >= 620
                ? 2
                : 1;
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: columns == 1 ? 3.2 : 2.2,
              children: [
                StatCard(
                  title: 'Total Revenue',
                  value: 'Unavailable',
                  icon: Icons.receipt_long_outlined,
                  accentColor: AppTheme.primaryBlue,
                  subtitle: 'Verified live records required',
                ),
                StatCard(
                  title: "Today's Collection",
                  value: 'Unavailable',
                  icon: Icons.check_circle_outline,
                  accentColor: AppTheme.successGreen,
                  subtitle: 'Verified live records required',
                ),
                StatCard(
                  title: "This Month's Revenue",
                  value: 'Unavailable',
                  icon: Icons.calendar_month_outlined,
                  accentColor: AppTheme.infoBlue,
                  subtitle: 'Verified live records required',
                ),
                StatCard(
                  title: 'Total Transactions',
                  value: 'Unavailable',
                  icon: Icons.swap_horiz_outlined,
                  accentColor: AppTheme.primaryBlue,
                  subtitle: 'Live transaction source required',
                ),
                StatCard(
                  title: 'Pending Amount',
                  value: 'Unavailable',
                  icon: Icons.pending_actions_outlined,
                  accentColor: AppTheme.warningOrange,
                  subtitle: 'Live transaction source required',
                ),
                StatCard(
                  title: 'Failed Transactions',
                  value: 'Unavailable',
                  icon: Icons.error_outline,
                  accentColor: AppTheme.criticalRed,
                  subtitle: 'Live transaction source required',
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          '${filtered.length} illustrative test transaction(s) match these filters. They are excluded from revenue totals.',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: filtered.isEmpty ? null : () => _export(filtered),
            icon: const Icon(Icons.download_outlined, size: 18),
            label: const Text('Download Excel-compatible CSV'),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'RECENT TRANSACTIONS  •  TEST DATA',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 12),
        DataTableWidget(
          emptyTitle: 'No test transactions match these filters',
          emptyIcon: Icons.payments_outlined,
          columns: const [
            DataColumn(label: Text('Trip ID')),
            DataColumn(label: Text('Vehicle')),
            DataColumn(label: Text('Driver')),
            DataColumn(label: Text('FSTP / Disposal Site')),
            DataColumn(label: Text('Amount')),
            DataColumn(label: Text('Method')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Reference / Receipt')),
            DataColumn(label: Text('Time')),
            DataColumn(label: Text('Details')),
          ],
          rows: filtered.map((payment) {
            final trip = widget.store.trips
                .where((item) => item.id == payment.tripId)
                .firstOrNull;
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    payment.tripCode,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(Text(payment.vehicleNumber)),
                DataCell(Text(trip?.driverName ?? '—')),
                DataCell(Text(payment.disposalLocationName)),
                DataCell(Text(_formatCurrency(payment.amount))),
                DataCell(Text(payment.method.label)),
                DataCell(
                  StatusBadge(
                    label: payment.isProviderVerified
                        ? payment.status.label
                        : '${payment.status.label} · test',
                    tone: switch (payment.status) {
                      PaymentStatus.paid => BadgeTone.success,
                      PaymentStatus.pending => BadgeTone.warning,
                      PaymentStatus.failed => BadgeTone.critical,
                    },
                  ),
                ),
                DataCell(Text(payment.referenceNumber)),
                DataCell(Text(AppFormatters.formatDateTime(payment.createdAt))),
                DataCell(
                  IconButton(
                    tooltip: 'View transaction details',
                    icon: const Icon(Icons.open_in_new_outlined, size: 18),
                    onPressed: () => _showTransactionDetails(payment),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        _unavailableAnalyticsSection(
          title: 'MONTHLY REVENUE ANALYTICS',
          description:
              'No live verified payment feed is connected. Test transactions are intentionally excluded from revenue charts and month-to-month comparisons.',
          icon: Icons.show_chart,
        ),
        const SizedBox(height: 16),
        _vehiclePaymentsSection(),
      ],
    );
  }

  Widget _demoNotice() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppTheme.infoBlueBg,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.25)),
    ),
    child: const Text(
      'TEST DATA ONLY — Payment records are illustrative and are not connected to a database or payment provider. No revenue totals are calculated from these records. This view is read-only; administrators cannot mark payments as paid.',
      style: TextStyle(
        color: AppTheme.infoBlue,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _filters(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppTheme.contentSectionBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppTheme.borderSubtle),
    ),
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 190,
          child: DropdownButtonFormField<PaymentPeriod>(
            initialValue: _period,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Date range'),
            items: const [
              DropdownMenuItem(
                value: PaymentPeriod.thisMonth,
                child: Text('This Month'),
              ),
              DropdownMenuItem(
                value: PaymentPeriod.lastMonth,
                child: Text('Last Month'),
              ),
              DropdownMenuItem(
                value: PaymentPeriod.lastThreeMonths,
                child: Text('Last 3 Months'),
              ),
              DropdownMenuItem(
                value: PaymentPeriod.lastSixMonths,
                child: Text('Last 6 Months'),
              ),
              DropdownMenuItem(
                value: PaymentPeriod.thisYear,
                child: Text('This Year'),
              ),
              DropdownMenuItem(
                value: PaymentPeriod.custom,
                child: Text('Custom range'),
              ),
            ],
            onChanged: (period) {
              if (period != null) _applyPeriod(period);
            },
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => _pickDate(context, isFrom: true),
          icon: const Icon(Icons.calendar_today, size: 16),
          label: Text('From ${AppFormatters.formatDate(_fromDate)}'),
        ),
        OutlinedButton.icon(
          onPressed: () => _pickDate(context, isFrom: false),
          icon: const Icon(Icons.calendar_today, size: 16),
          label: Text('To ${AppFormatters.formatDate(_toDate)}'),
        ),
        SizedBox(
          width: 220,
          child: DropdownButtonFormField<String?>(
            initialValue: _vehicleNumber,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Vehicle'),
            items: [
              const DropdownMenuItem(value: null, child: Text('All vehicles')),
              ...widget.store.vehicles.map(
                (vehicle) => DropdownMenuItem(
                  value: vehicle.registrationNumber,
                  child: Text(
                    vehicle.registrationNumber,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _vehicleNumber = value),
          ),
        ),
        SizedBox(
          width: 220,
          child: DropdownButtonFormField<String?>(
            initialValue: _ownerId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Owner'),
            items: [
              const DropdownMenuItem(value: null, child: Text('All owners')),
              ...widget.store.owners.map(
                (owner) => DropdownMenuItem(
                  value: owner.id,
                  child: Text(owner.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _ownerId = value),
          ),
        ),
        SizedBox(
          width: 240,
          child: DropdownButtonFormField<String?>(
            initialValue: _disposalLocationId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'FSTP'),
            items: [
              const DropdownMenuItem(value: null, child: Text('All FSTPs')),
              ...widget.store.disposalLocations.map(
                (location) => DropdownMenuItem(
                  value: location.id,
                  child: Text(location.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _disposalLocationId = value),
          ),
        ),
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<PaymentStatus?>(
            initialValue: _status,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Status'),
            items: [
              const DropdownMenuItem(value: null, child: Text('All statuses')),
              ...PaymentStatus.values.map(
                (status) =>
                    DropdownMenuItem(value: status, child: Text(status.label)),
              ),
            ],
            onChanged: (value) => setState(() => _status = value),
          ),
        ),
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<PaymentMethod?>(
            initialValue: _method,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Payment method'),
            items: [
              const DropdownMenuItem(value: null, child: Text('All methods')),
              ...PaymentMethod.values.map(
                (method) =>
                    DropdownMenuItem(value: method, child: Text(method.label)),
              ),
            ],
            onChanged: (value) => setState(() => _method = value),
          ),
        ),
        SizedBox(
          width: 280,
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search transactions',
              hintText: 'Trip, transaction, vehicle, reference',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: _resetFilters,
          icon: const Icon(Icons.restart_alt),
          label: const Text('Reset filters'),
        ),
      ],
    ),
  );

  Future<void> _pickDate(BuildContext context, {required bool isFrom}) async {
    final current = isFrom ? _fromDate : _toDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _fromDate = picked;
        if (_fromDate.isAfter(_toDate)) _toDate = picked;
      } else {
        _toDate = picked;
        if (_toDate.isBefore(_fromDate)) _fromDate = picked;
      }
      _period = PaymentPeriod.custom;
    });
  }

  void _resetFilters() {
    setState(() {
      _toDate = DateTime.now();
      _fromDate = _toDate.subtract(const Duration(days: 30));
      _period = PaymentPeriod.custom;
      _vehicleNumber = null;
      _ownerId = null;
      _disposalLocationId = null;
      _status = null;
      _method = null;
      _searchController.clear();
    });
  }

  void _applyPeriod(PaymentPeriod period) {
    final now = DateTime.now();
    setState(() {
      _period = period;
      switch (period) {
        case PaymentPeriod.thisMonth:
          _fromDate = DateTime(now.year, now.month);
          _toDate = now;
          break;
        case PaymentPeriod.lastMonth:
          _fromDate = DateTime(now.year, now.month - 1);
          _toDate = DateTime(now.year, now.month, 0);
          break;
        case PaymentPeriod.lastThreeMonths:
          _fromDate = DateTime(now.year, now.month - 2);
          _toDate = now;
          break;
        case PaymentPeriod.lastSixMonths:
          _fromDate = DateTime(now.year, now.month - 5);
          _toDate = now;
          break;
        case PaymentPeriod.thisYear:
          _fromDate = DateTime(now.year);
          _toDate = now;
          break;
        case PaymentPeriod.custom:
          break;
      }
    });
  }

  Widget _unavailableAnalyticsSection({
    required String title,
    required String description,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.mainBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.infoBlue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _vehiclePaymentsSection() {
    final vehicles = widget.store.vehicles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'VEHICLE-WISE PAYMENT OVERVIEW',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Per-vehicle payment totals and monthly comparisons are unavailable until verified live transactions are connected.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 12),
        DataTableWidget(
          emptyTitle: 'No vehicles registered',
          emptyIcon: Icons.local_shipping_outlined,
          columns: const [
            DataColumn(label: Text('Vehicle Number')),
            DataColumn(label: Text('Owner')),
            DataColumn(label: Text('Driver')),
            DataColumn(label: Text('Verified Transactions')),
            DataColumn(label: Text('Monthly Revenue')),
            DataColumn(label: Text('Total Revenue')),
            DataColumn(label: Text('Payment History')),
          ],
          rows: vehicles.map((vehicle) {
            final driver = widget.store.drivers
                .where((item) => item.id == vehicle.assignedDriverId)
                .firstOrNull;
            return DataRow(
              cells: [
                DataCell(Text(vehicle.registrationNumber)),
                DataCell(Text(vehicle.ownerName)),
                DataCell(
                  Text(driver?.name ?? vehicle.assignedDriverName ?? '—'),
                ),
                const DataCell(Text('Unavailable')),
                const DataCell(Text('Unavailable')),
                const DataCell(Text('Unavailable')),
                DataCell(
                  IconButton(
                    tooltip: 'View vehicle test transaction history',
                    icon: const Icon(Icons.receipt_long_outlined),
                    onPressed: () => _showVehicleHistory(vehicle),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _unavailableAnalyticsSection(
          title: 'MONTHLY VEHICLE REVENUE',
          description:
              'No revenue chart is shown because the available transaction records are illustrative test data and have no trusted provider verification.',
          icon: Icons.bar_chart,
        ),
      ],
    );
  }

  void _showTransactionDetails(PaymentModel payment) {
    final trip = widget.store.trips
        .where((item) => item.id == payment.tripId)
        .firstOrNull;
    final vehicle = widget.store.vehicles
        .where((item) => item.registrationNumber == payment.vehicleNumber)
        .firstOrNull;
    final owner = vehicle == null
        ? null
        : widget.store.owners
              .where((item) => item.id == vehicle.ownerId)
              .firstOrNull;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Transaction details · test record'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detail('Transaction ID', payment.id),
                _detail('Payment Order ID', 'Not available in demo record'),
                _detail('Trip ID', payment.tripCode),
                _detail('Vehicle', payment.vehicleNumber),
                _detail('Driver', trip?.driverName ?? 'Not available'),
                _detail('Owner', owner?.name ?? 'Not available'),
                _detail('FSTP / disposal site', payment.disposalLocationName),
                _detail('Amount', _formatCurrency(payment.amount)),
                _detail('Payment method', payment.method.label),
                _detail('Provider reference', payment.referenceNumber),
                _detail(
                  'Payment initiated',
                  AppFormatters.formatDateTime(payment.createdAt),
                ),
                _detail('Payment confirmed', 'Not available in demo record'),
                _detail(
                  'Payment status',
                  '${payment.status.label} · illustrative, unverified test data',
                ),
                _detail(
                  'Provider verification',
                  payment.isProviderVerified
                      ? 'Verified'
                      : 'Not verified — no live provider integration',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 155,
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );

  void _showVehicleHistory(VehicleModel vehicle) {
    final history =
        widget.store.payments
            .where(
              (payment) => payment.vehicleNumber == vehicle.registrationNumber,
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    PaymentStatus? statusFilter;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final visible = history
              .where(
                (payment) =>
                    (statusFilter == null || payment.status == statusFilter) &&
                    !payment.createdAt.isBefore(_startOfDay(_fromDate)) &&
                    payment.createdAt.isBefore(
                      _startOfDay(_toDate).add(const Duration(days: 1)),
                    ),
              )
              .toList();
          return AlertDialog(
            title: Text('Vehicle payments · ${vehicle.registrationNumber}'),
            content: SizedBox(
              width: 900,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TEST DATA ONLY. Revenue totals are unavailable; transactions below are illustrative and unverified. Date range: ${AppFormatters.formatDate(_fromDate)} – ${AppFormatters.formatDate(_toDate)}.',
                      style: TextStyle(color: AppTheme.warningOrange),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<PaymentStatus?>(
                      initialValue: statusFilter,
                      decoration: const InputDecoration(
                        labelText: 'Filter status',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('All statuses'),
                        ),
                        ...PaymentStatus.values.map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => statusFilter = value),
                    ),
                    const SizedBox(height: 12),
                    DataTableWidget(
                      emptyTitle: 'No matching test transactions',
                      emptyIcon: Icons.receipt_long_outlined,
                      columns: const [
                        DataColumn(label: Text('Trip ID')),
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('FSTP')),
                        DataColumn(label: Text('Amount')),
                        DataColumn(label: Text('Method')),
                        DataColumn(label: Text('Reference')),
                        DataColumn(label: Text('Status')),
                      ],
                      rows: visible
                          .map(
                            (payment) => DataRow(
                              onSelectChanged: (_) =>
                                  _showTransactionDetails(payment),
                              cells: [
                                DataCell(Text(payment.tripCode)),
                                DataCell(
                                  Text(
                                    AppFormatters.formatDateTime(
                                      payment.createdAt,
                                    ),
                                  ),
                                ),
                                DataCell(Text(payment.disposalLocationName)),
                                DataCell(Text(_formatCurrency(payment.amount))),
                                DataCell(Text(payment.method.label)),
                                DataCell(Text(payment.referenceNumber)),
                                DataCell(
                                  Text('${payment.status.label} · test'),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: visible.isEmpty ? null : () => _export(visible),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Export filtered CSV'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _export(List<PaymentModel> payments) {
    final rows = <List<String>>[
      [
        'Trip ID',
        'Vehicle',
        'FSTP',
        'Amount',
        'Method',
        'Status',
        'Reference / Receipt',
        'Time',
        'Data Source',
      ],
      ...payments.map(
        (payment) => [
          payment.tripCode,
          payment.vehicleNumber,
          payment.disposalLocationName,
          payment.amount.toStringAsFixed(2),
          payment.method.label,
          payment.status.label,
          payment.referenceNumber,
          payment.createdAt.toIso8601String(),
          'ILLUSTRATIVE TEST DATA - NOT A VERIFIED PAYMENT',
        ],
      ),
    ];
    downloadCsv('payment-details.csv', _toCsv(rows));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Payment CSV downloaded.')));
  }

  String _toCsv(List<List<String>> rows) =>
      rows.map((row) => row.map(_escapeCsv).join(',')).join('\r\n');

  String _escapeCsv(String value) => '"${value.replaceAll('"', '""')}"';

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _formatCurrency(double amount) => '₹${amount.toStringAsFixed(2)}';
}
