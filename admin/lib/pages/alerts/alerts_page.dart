import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/alert_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';

/// Alerts & Notifications management page.
class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  final _searchController = TextEditingController();
  AlertSeverity? _severityFilter;
  DateTime? _dateFilter;
  bool _showOnlyUnresolved = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.alerts.where((a) {
      final matchesQuery = query.isEmpty ||
          a.type.label.toLowerCase().contains(query) ||
          a.vehicleNumber.toLowerCase().contains(query) ||
          a.driverName.toLowerCase().contains(query) ||
          a.message.toLowerCase().contains(query);
      final matchesSeverity =
          _severityFilter == null || a.severity == _severityFilter;
      final matchesResolved = !_showOnlyUnresolved || !a.isResolved;
      final matchesDate = _dateFilter == null ||
          (a.createdAt.year == _dateFilter!.year &&
              a.createdAt.month == _dateFilter!.month &&
              a.createdAt.day == _dateFilter!.day);
      return matchesQuery &&
          matchesSeverity &&
          matchesResolved &&
          matchesDate;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.infoBlueBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.infoBlue.withValues(alpha: 0.25)),
          ),
          child: const Text(
            'Loaded-vehicle stoppage alerts (>5 minutes) are not enabled until the Collector Office confirms the rule.',
            style: TextStyle(
              color: AppTheme.infoBlue,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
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
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search alert, vehicle, driver...',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<AlertSeverity?>(
                  initialValue: _severityFilter,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('All Severities')),
                    ...AlertSeverity.values.map((s) =>
                        DropdownMenuItem(value: s, child: Text(s.label))),
                  ],
                  onChanged: (v) => setState(() => _severityFilter = v),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _dateFilter ?? DateTime(2026, 11, 30),
                    firstDate: DateTime(2025),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) setState(() => _dateFilter = picked);
                },
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(_dateFilter == null
                    ? 'Filter Date'
                    : AppFormatters.formatDate(_dateFilter!)),
              ),
              if (_dateFilter != null)
                TextButton(
                  onPressed: () => setState(() => _dateFilter = null),
                  child: const Text('Clear Date'),
                ),
              FilterChip(
                label: const Text('Unresolved Only'),
                selected: _showOnlyUnresolved,
                onSelected: (v) => setState(() => _showOnlyUnresolved = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataTableWidget(
          emptyTitle: 'No alerts match your filters',
          emptyIcon: Icons.notifications_off_outlined,
          columns: const [
            DataColumn(label: Text('Alert Type')),
            DataColumn(label: Text('Severity')),
            DataColumn(label: Text('Vehicle & Driver')),
            DataColumn(label: Text('Timestamp')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: filtered.map((a) {
            return DataRow(cells: [
              DataCell(Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.type.label,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    a.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                ],
              )),
              DataCell(StatusBadge(
                label: a.severity.label,
                tone: AppFormatters.alertSeverityTone(a.severity),
              )),
              DataCell(Text('${a.vehicleNumber}\n${a.driverName}',
                  style: const TextStyle(fontSize: 12))),
              DataCell(Text(AppFormatters.formatDateTime(a.createdAt))),
              DataCell(StatusBadge(
                label: a.isResolved ? 'Resolved' : 'Active',
                tone: a.isResolved ? BadgeTone.success : BadgeTone.critical,
              )),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'View Alert Details',
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    onPressed: () => _showAlertDetails(context, a),
                  ),
                  if (!a.isResolved)
                    ElevatedButton(
                      onPressed: () => _resolveDialog(context, a),
                      child: const Text('Resolve'),
                    ),
                ],
              )),
            ]);
          }).toList(),
        ),
      ],
    );
  }

  void _showAlertDetails(BuildContext context, AlertModel a) {
    CommonDialog.showInfo(
      context,
      title: 'Alert Details — ${a.type.label}',
      details: [
        MapEntry('Severity', a.severity.label),
        MapEntry('Vehicle', a.vehicleNumber),
        MapEntry('Trip ID', a.tripCode ?? 'N/A'),
        MapEntry('Driver', a.driverName),
        MapEntry('Reported At', AppFormatters.formatDateTime(a.createdAt)),
        MapEntry('Description', a.message),
        MapEntry('Status', a.isResolved ? 'Resolved' : 'Active'),
        if (a.isResolved)
          MapEntry('Resolution Remarks', a.resolutionRemarks),
      ],
    );
  }

  Future<void> _resolveDialog(BuildContext context, AlertModel a) async {
    final remarksCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Resolve Alert — ${a.vehicleNumber}'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.type.label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(a.message,
                    style: const TextStyle(
                        fontSize: 12.5, color: AppTheme.textSecondary)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: remarksCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Resolution Remarks *',
                    hintText: 'Describe action taken to resolve this alert...',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Resolution remarks are required'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Mark as Resolved'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      widget.store.resolveAlert(
        alertId: a.id,
        remarks: remarksCtrl.text.trim(),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Alert for ${a.vehicleNumber} resolved.')),
      );
    }
  }
}
