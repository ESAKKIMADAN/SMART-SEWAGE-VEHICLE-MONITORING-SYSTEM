import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';
import '../../models/models.dart';
import '../../services/store.dart';
import '../../widgets/common.dart';

class VehiclesPage extends StatefulWidget {
  const VehiclesPage({super.key, required this.store});
  final SuperAdminStore store;

  @override
  State<VehiclesPage> createState() => _VehiclesPageState();
}

class _VehiclesPageState extends State<VehiclesPage> {
  String _query = '';
  String? _panchayatId;
  VehicleStatus? _status;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final now = DateTime.now();
    final q = _query.toLowerCase();

    final list = store.vehicles.where((v) {
      if (_panchayatId != null && v.panchayatId != _panchayatId) return false;
      if (_status != null && v.status != _status) return false;
      if (q.isEmpty) return true;
      return v.registrationNumber.toLowerCase().contains(q) ||
          v.ownerName.toLowerCase().contains(q) ||
          (v.assignedDriverName ?? '').toLowerCase().contains(q);
    }).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageHeader(title: 'Vehicles', subtitle: '${list.length} of ${store.vehicles.length} shown'),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          SearchField(hint: 'Search vehicle, owner, driver', onChanged: (v) => setState(() => _query = v)),
          FilterDropdown<String>(
            label: 'Panchayat',
            value: _panchayatId,
            items: {for (final p in store.panchayats) p.id: p.name},
            onChanged: (v) => setState(() => _panchayatId = v),
          ),
          FilterDropdown<VehicleStatus>(
            label: 'Status',
            value: _status,
            items: {for (final s in VehicleStatus.values) s: s.label},
            onChanged: (v) => setState(() => _status = v),
          ),
        ]),
      ),
      DataCard(
        columns: const ['Vehicle', 'Panchayat', 'Type / Capacity', 'Owner', 'Driver', 'Status', 'Documents', 'Last GPS'],
        rows: [
          for (final v in list)
            DataRow(cells: [
              DataCell(Text(v.registrationNumber, style: const TextStyle(fontWeight: FontWeight.w600))),
              DataCell(Text(store.panchayatName(v.panchayatId))),
              DataCell(Text('${v.vehicleType} · ${v.capacityLitres} L')),
              DataCell(Text(v.ownerName)),
              DataCell(Text(v.assignedDriverName ?? '—')),
              DataCell(StatusBadge(v.status.label, vehicleTone(v.status))),
              DataCell(v.documentsExpiring(now)
                  ? const StatusBadge('Expiring / expired', Tone.orange)
                  : const StatusBadge('Valid', Tone.green)),
              DataCell(Text(v.hasLocation
                  ? (v.isGpsStale(now, AppConfig.gpsStaleMinutes) ? 'Offline · ' : '') + timeAgo(v.lastLocationUpdate)
                  : 'No GPS')),
            ]),
        ],
      ),
    ]);
  }
}
