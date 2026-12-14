import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/store.dart';
import '../../widgets/common.dart';

class LiveGpsPage extends StatefulWidget {
  const LiveGpsPage({super.key, required this.store});
  final SuperAdminStore store;

  @override
  State<LiveGpsPage> createState() => _LiveGpsPageState();
}

class _LiveGpsPageState extends State<LiveGpsPage> {
  final MapController _map = MapController();
  String? _panchayatId;
  String? _selectedId;

  // Default view: Chengalpattu district, Tamil Nadu.
  static const _defaultCenter = LatLng(12.69, 79.98);

  Color _markerColor(Vehicle v, DateTime now) {
    if (v.isGpsStale(now, AppConfig.gpsStaleMinutes)) return Colors.grey;
    return switch (v.status) {
      VehicleStatus.onTrip => AppTheme.green,
      VehicleStatus.maintenance => AppTheme.orange,
      VehicleStatus.inactive => AppTheme.red,
      _ => AppTheme.primary,
    };
  }

  void _focus(Vehicle v) {
    setState(() => _selectedId = v.id);
    if (v.hasLocation) _map.move(LatLng(v.lat!, v.lng!), 14);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final now = DateTime.now();
    final vehicles = store.vehicles.where((v) => _panchayatId == null || v.panchayatId == _panchayatId).toList();
    final located = vehicles.where((v) => v.hasLocation).toList();
    final selected = vehicles.where((v) => v.id == _selectedId).firstOrNull;

    final center = located.isEmpty
        ? _defaultCenter
        : LatLng(
            located.map((v) => v.lat!).reduce((a, b) => a + b) / located.length,
            located.map((v) => v.lng!).reduce((a, b) => a + b) / located.length,
          );

    final map = Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 560,
        child: FlutterMap(
          mapController: _map,
          options: MapOptions(initialCenter: center, initialZoom: located.length > 1 ? 11 : 13),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'in.gov.ssvms.super_admin',
            ),
            MarkerLayer(markers: [
              for (final v in located)
                Marker(
                  point: LatLng(v.lat!, v.lng!),
                  width: 120,
                  height: 56,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedId = v.id),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: v.id == _selectedId ? AppTheme.primary : AppTheme.border),
                        ),
                        child: Text(v.registrationNumber,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                      ),
                      Icon(Icons.local_shipping, size: 28, color: _markerColor(v, now)),
                    ]),
                  ),
                ),
            ]),
            const RichAttributionWidget(
              attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
            ),
          ],
        ),
      ),
    );

    final list = Card(
      child: SizedBox(
        height: 560,
        child: vehicles.isEmpty
            ? const EmptyState('No vehicles.')
            : ListView(children: [
                for (final v in vehicles)
                  ListTile(
                    selected: v.id == _selectedId,
                    selectedTileColor: AppTheme.blueBg,
                    leading: Icon(Icons.circle, size: 14, color: v.hasLocation ? _markerColor(v, now) : Colors.grey.shade300),
                    title: Text(v.registrationNumber, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${store.panchayatName(v.panchayatId)}\n'
                      '${v.assignedDriverName ?? 'No driver'} · ${v.hasLocation ? timeAgo(v.lastLocationUpdate) : 'No GPS'}',
                    ),
                    isThreeLine: true,
                    trailing: StatusBadge(v.status.label, vehicleTone(v.status)),
                    onTap: () => _focus(v),
                  ),
              ]),
      ),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageHeader(
        title: 'Live GPS',
        subtitle: '${located.length} of ${vehicles.length} vehicles reporting a location · updates automatically',
        actions: [
          FilterDropdown<String>(
            label: 'Panchayat',
            value: _panchayatId,
            items: {for (final p in store.panchayats) p.id: p.name},
            onChanged: (v) => setState(() {
              _panchayatId = v;
              _selectedId = null;
            }),
          ),
        ],
      ),
      LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 900) {
          return Column(children: [map, const SizedBox(height: 16), list]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: map),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: list),
        ]);
      }),
      if (selected != null) ...[
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(spacing: 32, runSpacing: 8, children: [
              _info('Vehicle', selected.registrationNumber),
              _info('Panchayat', store.panchayatName(selected.panchayatId)),
              _info('Driver', selected.assignedDriverName ?? '—'),
              _info('Status', selected.status.label),
              _info('Last update', fmtDateTime(selected.lastLocationUpdate)),
              _info('Position', selected.hasLocation
                  ? '${selected.lat!.toStringAsFixed(5)}, ${selected.lng!.toStringAsFixed(5)}'
                  : 'No GPS'),
            ]),
          ),
        ),
      ],
    ]);
  }

  Widget _info(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.slate, fontSize: 12)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      );
}
