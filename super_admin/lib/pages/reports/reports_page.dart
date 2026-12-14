import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../models/models.dart';
import '../../services/store.dart';
import '../../widgets/common.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.store});
  final SuperAdminStore store;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  /// Number of days to include; null = all time.
  int? _days = 30;

  List<List<String>> _buildRows() {
    final store = widget.store;
    final since = _days == null ? null : DateTime.now().subtract(Duration(days: _days!));
    bool inPeriod(DateTime d) => since == null || d.isAfter(since);

    return [
      for (final p in store.panchayats)
        () {
          final trips = store.trips.where((t) => t.panchayatId == p.id && inPeriod(t.scheduledAt)).toList();
          final done = trips.where((t) => t.status == TripStatus.completed).length;
          final cancelled = trips.where((t) => t.status == TripStatus.cancelled).length;
          final alerts = store.alerts.where((a) => a.panchayatId == p.id && inPeriod(a.createdAt)).toList();
          final pct = trips.isEmpty ? '—' : '${(done * 100 / trips.length).round()}%';
          return [
            p.name,
            '${store.vehicles.where((v) => v.panchayatId == p.id).length}',
            '${trips.length}',
            '$done',
            '$cancelled',
            pct,
            '${trips.where((t) => t.status == TripStatus.completed && t.hasPhoto && t.verification == Verification.rejected).length}',
            '${alerts.length}',
            '${alerts.where((a) => !a.isResolved).length}',
          ];
        }(),
    ];
  }

  static const _columns = [
    'Panchayat',
    'Vehicles',
    'Trips',
    'Completed',
    'Cancelled',
    'Completion',
    'Photos rejected',
    'Alerts',
    'Open alerts',
  ];

  String _csv(List<List<String>> rows) {
    String cell(String s) => '"${s.replaceAll('"', '""')}"';
    return [_columns, ...rows].map((r) => r.map(cell).join(',')).join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageHeader(
        title: 'Reports',
        subtitle: 'Panchayat-wise summary',
        actions: [
          FilterDropdown<int>(
            label: 'Period',
            value: _days,
            items: const {7: 'Last 7 days', 30: 'Last 30 days', 90: 'Last 90 days'},
            onChanged: (v) => setState(() => _days = v), // "All" = all time
          ),
          OutlinedButton.icon(
            onPressed: rows.isEmpty
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: _csv(rows)));
                    if (context.mounted) showSnack(context, 'Report copied. Paste it into Excel or Sheets.');
                  },
            icon: const Icon(Icons.copy),
            label: const Text('Copy as CSV'),
          ),
        ],
      ),
      DataCard(
        columns: _columns,
        rows: [
          for (final r in rows)
            DataRow(cells: [
              DataCell(Text(r[0], style: const TextStyle(fontWeight: FontWeight.w600))),
              for (final v in r.skip(1)) DataCell(Text(v)),
            ]),
        ],
      ),
    ]);
  }
}
