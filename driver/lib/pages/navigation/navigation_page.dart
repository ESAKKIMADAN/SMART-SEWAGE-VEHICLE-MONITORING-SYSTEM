import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/geo_utils.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Feature 2: Simple bilingual navigation to Pickup and Disposal locations.
class NavigationPage extends StatelessWidget {
  const NavigationPage({super.key, required this.store});

  final DriverStore store;

  Future<void> _openMapsNavigation(
    BuildContext context, {
    required double latitude,
    required double longitude,
    required String label,
  }) async {
    final googleMapsUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=driving',
    );
    final launched = await launchUrl(
      googleMapsUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$label ($latitude, $longitude)'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final trip = store.activeTrip;
    final disposal = store.activeDisposalLocation;
    final gps = store.currentGps;
    final geofence = store.activeDisposalGeofence;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: s.myLocation,
          trailing: TextButton.icon(
            onPressed: store.isBusy ? null : store.captureSingleGpsFix,
            icon: const Icon(Icons.my_location, size: 18),
            label: Text(s.updateGps),
          ),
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
                      label: s.timeLabel,
                      value: formatDateTime(gps.recordedAt),
                    ),
                  ],
                ),
        ),
        if (trip == null)
          SectionCard(title: s.currentTrip, child: Text(s.noTrips))
        else ...[
          SectionCard(
            title: '1. ${s.pickupPlace}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyValueRow(label: s.pickupPlace, value: trip.collectionLocation),
                if (trip.collectionLat != null &&
                    trip.collectionLng != null) ...[
                  if (gps != null)
                    KeyValueRow(
                      label: s.distance,
                      value: GeoUtils.formatDistance(
                        GeoUtils.distanceMeters(
                          latitudeA: gps.latitude,
                          longitudeA: gps.longitude,
                          latitudeB: trip.collectionLat!,
                          longitudeB: trip.collectionLng!,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: () => _openMapsNavigation(
                        context,
                        latitude: trip.collectionLat!,
                        longitude: trip.collectionLng!,
                        label: trip.collectionLocation,
                      ),
                      icon: const Icon(Icons.directions),
                      label: Text(s.openGoogleMaps),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SectionCard(
            title: '2. ${s.dumpPlace}',
            trailing: geofence == null
                ? null
                : StatusChip(
                    label: geofence.isInside
                        ? s.insideDumpArea
                        : s.outsideDumpArea,
                    color: geofence.isInside ? Colors.green : Colors.orange,
                  ),
            child: disposal == null
                ? Text(trip.disposalLocationName)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      KeyValueRow(label: s.dumpPlace, value: disposal.name),
                      if (gps != null)
                        KeyValueRow(
                          label: s.distance,
                          value: GeoUtils.formatDistance(
                            GeoUtils.distanceMeters(
                              latitudeA: gps.latitude,
                              longitudeA: gps.longitude,
                              latitudeB: disposal.latitude,
                              longitudeB: disposal.longitude,
                            ),
                          ),
                        ),
                      KeyValueRow(
                        label: s.siteContact,
                        value:
                            '${disposal.contactPerson} (${disposal.contactNumber})',
                      ),
                      if (disposal.instructions.isNotEmpty)
                        KeyValueRow(
                          label: s.notesLabel,
                          value: disposal.instructions,
                        ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: () => _openMapsNavigation(
                            context,
                            latitude: disposal.latitude,
                            longitude: disposal.longitude,
                            label: disposal.name,
                          ),
                          icon: const Icon(Icons.navigation),
                          label: Text(s.openGoogleMaps),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}
