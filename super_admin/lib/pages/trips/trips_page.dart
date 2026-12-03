import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/store.dart';
import '../../widgets/common.dart';

class TripsPage extends StatefulWidget {
  const TripsPage({super.key, required this.store});
  final SuperAdminStore store;

  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<TripsPage> {
  String _query = '';
  String? _panchayatId;
  TripStatus? _status;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final q = _query.toLowerCase();

    final list = store.trips.where((t) {
      if (_panchayatId != null && t.panchayatId != _panchayatId) return false;
      if (_status != null && t.status != _status) return false;
      if (q.isEmpty) return true;
      return t.tripCode.toLowerCase().contains(q) ||
          t.vehicleNumber.toLowerCase().contains(q) ||
          t.driverName.toLowerCase().contains(q);
    }).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageHeader(title: 'Trips', subtitle: '${list.length} of ${store.trips.length} shown (latest 1000)'),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          SearchField(hint: 'Search trip, vehicle, driver', onChanged: (v) => setState(() => _query = v)),
          FilterDropdown<String>(
            label: 'Panchayat',
            value: _panchayatId,
            items: {for (final p in store.panchayats) p.id: p.name},
            onChanged: (v) => setState(() => _panchayatId = v),
          ),
          FilterDropdown<TripStatus>(
            label: 'Status',
            value: _status,
            items: {for (final s in TripStatus.values) s: s.label},
            onChanged: (v) => setState(() => _status = v),
          ),
        ]),
      ),
      DataCard(
        columns: const ['Trip', 'Panchayat', 'Vehicle / Driver', 'Route', 'Scheduled', 'Status', 'Photo', ''],
        rows: [
          for (final t in list.take(200))
            DataRow(
              onSelectChanged: (_) => showDialog<void>(
                context: context,
                builder: (_) => _TripDialog(store: store, trip: t),
              ),
              cells: [
                DataCell(Text(t.tripCode, style: const TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text(store.panchayatName(t.panchayatId))),
                DataCell(Text('${t.vehicleNumber}\n${t.driverName}')),
                DataCell(Text('${t.collectionLocation}\n→ ${t.disposalLocationName}')),
                DataCell(Text(fmtDateTime(t.scheduledAt))),
                DataCell(StatusBadge(t.status.label, tripTone(t.status))),
                DataCell(t.hasPhoto
                    ? StatusBadge(t.verification.label, verificationTone(t.verification))
                    : const Text('—')),
                const DataCell(Icon(Icons.chevron_right)),
              ],
            ),
        ],
      ),
      if (list.length > 200)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('Showing the first 200 matches. Use the filters to narrow down.',
              style: TextStyle(color: AppTheme.slate)),
        ),
    ]);
  }
}

class _TripDialog extends StatelessWidget {
  const _TripDialog({required this.store, required this.trip});
  final SuperAdminStore store;
  final Trip trip;

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 130, child: Text(k, style: const TextStyle(color: AppTheme.slate))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Trip ${trip.tripCode}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              _row('Panchayat', store.panchayatName(trip.panchayatId)),
              _row('Vehicle', trip.vehicleNumber),
              _row('Driver', trip.driverName),
              _row('Collection', trip.collectionLocation),
              _row('Disposal', trip.disposalLocationName),
              _row('Scheduled', fmtDateTime(trip.scheduledAt)),
              _row('Started', fmtDateTime(trip.startedAt)),
              _row('Completed', fmtDateTime(trip.completedAt)),
              _row('Status', '${trip.status.label} (${trip.progressPercent}%)'),
              const Divider(height: 24),
              const Text('Disposal photo', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (!trip.hasPhoto)
                const Text('No verification proof recorded.', style: TextStyle(color: AppTheme.slate))
              else ...[
                _row('Verified at', fmtDateTime(trip.photoTimestamp)),
                _row('Location', trip.photoLat == null
                    ? '—'
                    : '${trip.photoLat!.toStringAsFixed(5)}, ${trip.photoLng!.toStringAsFixed(5)}'),
                _row('Auto check', trip.mlVerified ? 'Tanker + Plate Verified' : 'Not verified'),
                if (trip.mlLabels.isNotEmpty) _row('ML Labels', trip.mlLabels),
                _row('Admin review', trip.verification.label),
                if (trip.verificationRemarks.isNotEmpty) _row('Remarks', trip.verificationRemarks),
                const SizedBox(height: 8),
                if ((trip.disposalPhotoPath ?? '').startsWith('live-scanner://'))
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.greenBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.qr_code_scanner, color: AppTheme.green),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Verified via Live Camera ML + Plate Scanner (${trip.vehicleNumber}) inside disposal geofence.',
                            style: const TextStyle(color: AppTheme.green, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  FutureBuilder<String?>(
                    future: trip.disposalPhotoPath!.startsWith('http')
                        ? Future.value(trip.disposalPhotoPath)
                        : store.repo.photoUrl(trip.disposalPhotoPath!),
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
                      }
                      final url = snap.data;
                      if (url == null) {
                        return const Text('Photo preview unavailable.', style: TextStyle(color: AppTheme.slate));
                      }
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          url,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Text('Could not load photo.', style: TextStyle(color: AppTheme.red)),
                        ),
                      );
                    },
                  ),
              ],
            ]),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      );
}
