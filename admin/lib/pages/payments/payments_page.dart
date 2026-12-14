import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/file_export.dart';
import '../../core/utils/formatters.dart';
import '../../models/payment_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  late DateTime _fromDate;
  late DateTime _toDate;
  String? _vehicleNumber;
  String? _disposalLocationId;
  PaymentStatus? _status;

  @override
  void initState() {
    super.initState();
    _toDate = DateTime.now();
    _fromDate = _toDate.subtract(const Duration(days: 30));
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.store.payments.where((payment) {
      final date = payment.createdAt;
      final matchesDate = !date.isBefore(_startOfDay(_fromDate)) &&
          !date.isAfter(_endOfDay(_toDate));
      return matchesDate &&
          (_vehicleNumber == null ||
              payment.vehicleNumber == _vehicleNumber) &&
          (_disposalLocationId == null ||
              payment.disposalLocationId == _disposalLocationId) &&
          (_status == null || payment.status == _status);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final paid = filtered
        .where((payment) => payment.status == PaymentStatus.paid)
        .fold<double>(0, (total, payment) => total + payment.amount);
    final pending = filtered
        .where((payment) => payment.status != PaymentStatus.paid)
        .fold<double>(0, (total, payment) => total + payment.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _demoNotice(),
        const SizedBox(height: 16),
        _filters(context),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 800 ? 3 : 1;
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: columns == 1 ? 3.2 : 2.4,
              children: [
                StatCard(
                  title: 'Matching Payments',
                  value: '${filtered.length}',
                  icon: Icons.receipt_long_outlined,
                  accentColor: AppTheme.primaryBlue,
                ),
                StatCard(
                  title: 'Confirmed Paid',
                  value: 'Rs. ${paid.toStringAsFixed(0)}',
                  icon: Icons.check_circle_outline,
                  accentColor: AppTheme.successGreen,
                ),
                StatCard(
                  title: 'Pending / Failed',
                  value: 'Rs. ${pending.toStringAsFixed(0)}',
                  icon: Icons.pending_actions_outlined,
                  accentColor: AppTheme.warningOrange,
                ),
              ],
            );
          },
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
        DataTableWidget(
          emptyTitle: 'No payments match these filters',
          emptyIcon: Icons.payments_outlined,
          columns: const [
            DataColumn(label: Text('Trip ID')),
            DataColumn(label: Text('Vehicle')),
            DataColumn(label: Text('FSTP / Disposal Site')),
            DataColumn(label: Text('Amount')),
            DataColumn(label: Text('Method')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Reference / Receipt')),
            DataColumn(label: Text('Time')),
          ],
          rows: filtered.map((payment) {
            return DataRow(cells: [
              DataCell(Text(payment.tripCode,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
              DataCell(Text(payment.vehicleNumber)),
              DataCell(Text(payment.disposalLocationName)),
              DataCell(Text('Rs. ${payment.amount.toStringAsFixed(0)}')),
              DataCell(Text(payment.method.label)),
              DataCell(StatusBadge(
                label: payment.status.label,
                tone: switch (payment.status) {
                  PaymentStatus.paid => BadgeTone.success,
                  PaymentStatus.pending => BadgeTone.warning,
                  PaymentStatus.failed => BadgeTone.critical,
                },
              )),
              DataCell(Text(payment.referenceNumber)),
              DataCell(Text(AppFormatters.formatDateTime(payment.createdAt))),
            ]);
          }).toList(),
        ),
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
          'TEST DATA — Payment records are illustrative. This is a read-only view; admins cannot mark payments as paid.',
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
                  const DropdownMenuItem(
                      value: null, child: Text('All vehicles')),
                  ...widget.store.vehicles.map((vehicle) =>
                      DropdownMenuItem(
                        value: vehicle.registrationNumber,
                        child: Text(
                          vehicle.registrationNumber,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )),
                ],
                onChanged: (value) => setState(() => _vehicleNumber = value),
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
                  ...widget.store.disposalLocations.map((location) =>
                      DropdownMenuItem(
                        value: location.id,
                        child: Text(location.name,
                            overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (value) =>
                    setState(() => _disposalLocationId = value),
              ),
            ),
            SizedBox(
              width: 180,
              child: DropdownButtonFormField<PaymentStatus?>(
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status'),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('All statuses')),
                  ...PaymentStatus.values.map((status) =>
                      DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      )),
                ],
                onChanged: (value) => setState(() => _status = value),
              ),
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
      } else {
        _toDate = picked;
      }
    });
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
      ],
      ...payments.map((payment) => [
            payment.tripCode,
            payment.vehicleNumber,
            payment.disposalLocationName,
            payment.amount.toStringAsFixed(2),
            payment.method.label,
            payment.status.label,
            payment.referenceNumber,
            payment.createdAt.toIso8601String(),
          ]),
    ];
    downloadCsv('payment-details.csv', _toCsv(rows));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment CSV downloaded.')),
    );
  }

  String _toCsv(List<List<String>> rows) => rows
      .map((row) => row.map(_escapeCsv).join(','))
      .join('\r\n');

  String _escapeCsv(String value) => '"${value.replaceAll('"', '""')}"';

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
}
