import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/store.dart';
import '../../widgets/common.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key, required this.store});
  final SuperAdminStore store;

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  String? _panchayatId;
  AlertSeverity? _severity;
  bool _openOnly = true;

  Future<void> _resolve(AlertItem a) async {
    final remarks = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resolve alert'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: remarks,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Resolution remarks (what was done?)'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (remarks.text.trim().isNotEmpty) Navigator.pop(ctx, true);
            },
            child: const Text('Mark resolved'),
          ),
        ],
      ),
    );
    final text = remarks.text.trim();
    if (ok != true || !mounted) return;
    final err = await widget.store.resolveAlert(a.id, text);
    if (!mounted) return;
    showSnack(context, err ?? 'Alert resolved.', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final list = store.alerts.where((a) {
      if (_openOnly && a.isResolved) return false;
      if (_panchayatId != null && a.panchayatId != _panchayatId) return false;
      if (_severity != null && a.severity != _severity) return false;
      return true;
    }).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageHeader(title: 'Alerts', subtitle: '${list.length} shown · ${store.openAlerts} open in total'),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          FilterDropdown<String>(
            label: 'Panchayat',
            value: _panchayatId,
            items: {for (final p in store.panchayats) p.id: p.name},
            onChanged: (v) => setState(() => _panchayatId = v),
          ),
          FilterDropdown<AlertSeverity>(
            label: 'Severity',
            value: _severity,
            items: {for (final s in AlertSeverity.values) s: s.label},
            onChanged: (v) => setState(() => _severity = v),
          ),
          FilterChip(
            label: const Text('Open only'),
            selected: _openOnly,
            onSelected: (v) => setState(() => _openOnly = v),
          ),
        ]),
      ),
      if (list.isEmpty) const Card(child: EmptyState('No alerts match.', icon: Icons.check_circle_outline)),
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      StatusBadge(a.severity.label, severityTone(a.severity)),
                      Text(a.type.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (a.isResolved) const StatusBadge('Resolved', Tone.green),
                    ]),
                    const SizedBox(height: 6),
                    Text(a.message),
                    const SizedBox(height: 4),
                    Text(
                      '${store.panchayatName(a.panchayatId)} · ${a.vehicleNumber} · ${a.driverName}'
                      '${a.tripCode == null ? '' : ' · ${a.tripCode}'} · ${fmtDateTime(a.createdAt)}',
                      style: const TextStyle(color: AppTheme.slate, fontSize: 12),
                    ),
                    if (a.isResolved && a.resolutionRemarks.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('Resolution: ${a.resolutionRemarks}',
                            style: const TextStyle(color: AppTheme.green, fontSize: 12)),
                      ),
                  ]),
                ),
                if (!a.isResolved)
                  OutlinedButton(onPressed: () => _resolve(a), child: const Text('Resolve')),
              ]),
            ),
          ),
        ),
    ]);
  }
}
