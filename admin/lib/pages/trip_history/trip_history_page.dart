import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/trip_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/common_dialog.dart';
import '../../widgets/data_table_widget.dart';
import '../../widgets/status_badge.dart';
import '../assignments/trip_assignment_page.dart';
import '../photos/disposal_verification_page.dart';

enum _TripSection { history, assign, verify }

/// Trip History page with Trip ID / Vehicle search, Date/Driver/Status filters,
/// plus integrated Dispatch & Disposal Verification tabs.
class TripHistoryPage extends StatefulWidget {
  const TripHistoryPage({super.key, required this.store, this.initialQuery = ''});

  final PanchayatAdminStore store;
  final String initialQuery;

  @override
  State<TripHistoryPage> createState() => _TripHistoryPageState();
}

class _TripHistoryPageState extends State<TripHistoryPage> {
  _TripSection _section = _TripSection.history;
  late TextEditingController _searchController;
  String? _driverFilter;
  TripStatus? _statusFilter;
  DateTime? _dateFilter;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.store.trips.where((t) {
      final matchesQuery = query.isEmpty ||
          t.tripCode.toLowerCase().contains(query) ||
          t.vehicleNumber.toLowerCase().contains(query);
      final matchesDriver =
          _driverFilter == null || t.driverId == _driverFilter;
      final matchesStatus = _statusFilter == null || t.status == _statusFilter;
      final matchesDate = _dateFilter == null ||
          (t.scheduledAt.year == _dateFilter!.year &&
              t.scheduledAt.month == _dateFilter!.month &&
              t.scheduledAt.day == _dateFilter!.day);
      return matchesQuery && matchesDriver && matchesStatus && matchesDate;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SegmentedButton<_TripSection>(
            segments: [
              const ButtonSegment(
                value: _TripSection.history,
                icon: Icon(Icons.history_outlined),
                label: Text('Trip History'),
              ),
              const ButtonSegment(
                value: _TripSection.assign,
                icon: Icon(Icons.assignment_add),
                label: Text('Dispatch Trip'),
              ),
              ButtonSegment(
                value: _TripSection.verify,
                icon: const Icon(Icons.verified_outlined),
                label: Text(
                  'Verify Disposals (${widget.store.pendingVerificationCount})',
                ),
              ),
            ],
            selected: {_section},
            onSelectionChanged: (selection) {
              setState(() => _section = selection.first);
            },
          ),
        ),
        if (_section == _TripSection.assign)
          TripAssignmentPage(store: widget.store)
        else if (_section == _TripSection.verify)
          DisposalVerificationPage(store: widget.store)
        else ...[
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
                    hintText: 'Search Trip ID or Vehicle No...',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String?>(
                  initialValue: _driverFilter,
                  decoration: const InputDecoration(labelText: 'Driver'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Drivers')),
                    ...widget.store.drivers.map((d) =>
                        DropdownMenuItem(value: d.id, child: Text(d.name))),
                  ],
                  onChanged: (v) => setState(() => _driverFilter = v),
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<TripStatus?>(
                  initialValue: _statusFilter,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('All Statuses')),
                    ...TripStatus.values.map((s) =>
                        DropdownMenuItem(value: s, child: Text(s.label))),
                  ],
                  onChanged: (v) => setState(() => _statusFilter = v),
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
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataTableWidget(
          emptyTitle: 'No trips found for the selected filters',
          emptyIcon: Icons.history_outlined,
          columns: const [
            DataColumn(label: Text('Trip ID')),
            DataColumn(label: Text('Vehicle Number')),
            DataColumn(label: Text('Driver Name')),
            DataColumn(label: Text('Collection Location')),
            DataColumn(label: Text('Disposal Destination')),
            DataColumn(label: Text('Start Date & Time')),
            DataColumn(label: Text('Completion Date & Time')),
            DataColumn(label: Text('Trip Status')),
            DataColumn(label: Text('Details')),
          ],
          rows: filtered.map((t) {
            return DataRow(cells: [
              DataCell(Text(t.tripCode,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
              DataCell(Text(t.vehicleNumber)),
              DataCell(Text(t.driverName)),
              DataCell(Text(t.collectionLocation)),
              DataCell(Text(t.disposalLocationName)),
              DataCell(Text(t.startedAt != null
                  ? AppFormatters.formatDateTime(t.startedAt!)
                  : 'Not started')),
              DataCell(Text(t.completedAt != null
                  ? AppFormatters.formatDateTime(t.completedAt!)
                  : '—')),
              DataCell(StatusBadge(
                label: t.status.label,
                tone: AppFormatters.tripStatusTone(t.status),
              )),
              DataCell(IconButton(
                tooltip: 'View Complete Trip Details',
                icon: const Icon(Icons.visibility_outlined, size: 18),
                onPressed: () => CommonDialog.showInfo(
                  context,
                  title: 'Complete Trip Details — ${t.tripCode}',
                  details: [
                    MapEntry('Trip ID', t.tripCode),
                    MapEntry('Vehicle', t.vehicleNumber),
                    MapEntry('Driver', t.driverName),
                    MapEntry('Collection Location', t.collectionLocation),
                    MapEntry('Disposal Destination', t.disposalLocationName),
                    MapEntry(
                        'Route', '${t.collectionLocation} → ${t.disposalLocationName}'),
                    MapEntry('Scheduled',
                        AppFormatters.formatDateTime(t.scheduledAt)),
                    MapEntry(
                        'Started',
                        t.startedAt != null
                            ? AppFormatters.formatDateTime(t.startedAt!)
                            : 'N/A'),
                    MapEntry(
                        'Completed',
                        t.completedAt != null
                            ? AppFormatters.formatDateTime(t.completedAt!)
                            : 'N/A'),
                    MapEntry('Status', t.status.label),
                    MapEntry(
                      'FSTP Vehicle Photo',
                      t.samplePhotoTitle == null
                          ? 'No photo recorded'
                          : 'Sample photo placeholder: ${t.samplePhotoTitle}',
                    ),
                    MapEntry('Instructions', t.instructions),
                  ],
                ),
              )),
            ]);
          }).toList(),
        ),
        ],
      ],
    );
  }
}
