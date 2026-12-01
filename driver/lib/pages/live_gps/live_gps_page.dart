import 'package:flutter/material.dart';

import '../../core/utils/geo_utils.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Feature 3: Simple GPS tracking controls with collapsed demo test options.
class LiveGpsPage extends StatelessWidget {
  const LiveGpsPage({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final gps = store.currentGps;
    final trip = store.activeTrip;
    final disposal = store.activeDisposalLocation;
    final geofence = store.activeDisposalGeofence;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: s.gpsTracking,
          trailing: StatusChip(
            label: store.isTrackingLive ? s.gpsOn : s.gpsOff,
            color: store.isTrackingLive ? Colors.green : Colors.grey,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (trip != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '${trip.tripCode} • ${s.tripStatusLabel(trip.status)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: store.isTrackingLive
                            ? null
                            : () => store.startLiveTracking(simulated: false),
                        icon: const Icon(Icons.gps_fixed),
                        label: Text(s.startGps),
                      ),
                    ),
                  ),
                  if (store.isTrackingLive) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: FilledButton.tonalIcon(
                          onPressed: store.stopLiveTracking,
                          icon: const Icon(Icons.stop),
                          label: Text(s.stopGps),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (store.stoppageWarningActive) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    border: Border.all(color: Colors.orange),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    s.stoppageAlertBox,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
        SectionCard(
          title: s.myLocation,
          child: gps == null
              ? Text(s.gpsOff)
              : Column(
                  children: [
                    KeyValueRow(
                      label: 'GPS',
                      value:
                          '${gps.latitude.toStringAsFixed(5)}, ${gps.longitude.toStringAsFixed(5)}',
                    ),
                    KeyValueRow(
                      label: s.speed,
                      value: '${gps.speedKmh.toStringAsFixed(1)} km/h',
                    ),
                    KeyValueRow(
                      label: s.stoppedTime,
                      value: '${store.stoppedSeconds} s',
                    ),
                    if (geofence != null)
                      KeyValueRow(
                        label: s.dumpPlace,
                        value:
                            '${GeoUtils.formatDistance(geofence.distanceMeters)} (${geofence.isInside ? s.insideDumpArea : s.outsideDumpArea})',
                        valueColor:
                            geofence.isInside ? Colors.green : Colors.orange,
                      ),
                  ],
                ),
        ),
        Card(
          child: ExpansionTile(
            title: Text(
              s.demoGpsTools,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: store.isTrackingLive
                        ? null
                        : () => store.startLiveTracking(simulated: true),
                    child: const Text('Start Demo GPS'),
                  ),
                  if (trip?.collectionLat != null &&
                      trip?.collectionLng != null)
                    OutlinedButton(
                      onPressed: () => store.emitSimulatedPoint(
                        latitude: trip!.collectionLat!,
                        longitude: trip.collectionLng!,
                        speedMps: 6.5,
                      ),
                      child: const Text('Move to Pickup'),
                    ),
                  if (disposal != null)
                    OutlinedButton(
                      onPressed: () => store.emitSimulatedPoint(
                        latitude: disposal.latitude,
                        longitude: disposal.longitude,
                        speedMps: 4.0,
                      ),
                      child: const Text('Move Inside Dump Site'),
                    ),
                  if (gps != null)
                    OutlinedButton(
                      onPressed: () async {
                        final now = DateTime.now();
                        await store.emitSimulatedPoint(
                          latitude: gps.latitude,
                          longitude: gps.longitude,
                          speedMps: 0.0,
                          timestamp: now.subtract(
                            Duration(
                              seconds: store.config.stoppageThresholdSeconds + 10,
                            ),
                          ),
                        );
                        await store.emitSimulatedPoint(
                          latitude: gps.latitude,
                          longitude: gps.longitude,
                          speedMps: 0.0,
                          timestamp: now,
                        );
                      },
                      child: const Text('Test Stoppage'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
