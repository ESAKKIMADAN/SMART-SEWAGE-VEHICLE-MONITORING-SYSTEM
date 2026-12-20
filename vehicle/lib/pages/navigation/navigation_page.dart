import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/geo_utils.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Live GPS & FSTP Navigation screen.
class NavigationPage extends StatelessWidget {
  const NavigationPage({super.key, required this.store});

  final DriverStore store;

  Future<void> _launchMaps(double lat, double lng) async {
    final navUri = Uri.parse('google.navigation:q=$lat,$lng&mode=d');
    if (await canLaunchUrl(navUri)) {
      await launchUrl(navUri, mode: LaunchMode.externalApplication);
      return;
    }
    final webUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    await launchUrl(webUri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final gps = store.currentGps;
    final fstp = store.activeDisposalLocation;
    final center = gps != null
        ? LatLng(gps.latitude, gps.longitude)
        : (fstp != null
            ? LatLng(fstp.latitude, fstp.longitude)
            : const LatLng(12.6921, 79.9760));

    final distance = store.distanceToDisposalMeters;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: fstp != null ? 'Navigate to ${fstp.name}' : 'Live GPS Map',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 280,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    options: MapOptions(initialCenter: center, initialZoom: 13),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.sewage_vehicle_app',
                      ),
                      MarkerLayer(
                        markers: [
                          if (gps != null)
                            Marker(
                              point: LatLng(gps.latitude, gps.longitude),
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.local_shipping,
                                color: Color(0xFF0B6E31),
                                size: 32,
                              ),
                            ),
                          if (fstp != null)
                            Marker(
                              point: LatLng(fstp.latitude, fstp.longitude),
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.factory,
                                color: Colors.red,
                                size: 32,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (gps != null)
                Text(
                  'GPS: ${gps.latitude.toStringAsFixed(5)}, ${gps.longitude.toStringAsFixed(5)} (±${gps.accuracyMeters.toStringAsFixed(0)} m)',
                ),
              if (distance != null)
                Text(
                  'Distance to FSTP: ${GeoUtils.formatDistance(distance)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              if (fstp != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0B6E31),
                    ),
                    onPressed: () => _launchMaps(fstp.latitude, fstp.longitude),
                    icon: const Icon(Icons.navigation),
                    label: const Text(
                      'Open Google Maps Navigation',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
