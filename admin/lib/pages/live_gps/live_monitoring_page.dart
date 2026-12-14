import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geofence_utils.dart';
import '../../models/disposal_location_model.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/status_badge.dart';

Widget _buildDemoNotice() => Container(
  width: double.infinity,
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  decoration: BoxDecoration(
    color: AppTheme.warningOrangeBg,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: AppTheme.warningOrange.withValues(alpha: 0.35)),
  ),
  child: const Text(
    'TEST DATA — Positions are illustrative; live GPS/backend integration is not connected.',
    style: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: AppTheme.warningOrange,
    ),
  ),
);

/// Live Vehicle Monitoring dashboard (uses local demonstration coordinates only).
/// Live Vehicle Monitoring dashboard (OpenStreetMap + Supabase Realtime when connected).
class LiveMonitoringPage extends StatefulWidget {
  const LiveMonitoringPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<LiveMonitoringPage> createState() => _LiveMonitoringPageState();
}

class _LiveMonitoringPageState extends State<LiveMonitoringPage> {
  String? _selectedVehicleId;

  @override
  Widget build(BuildContext context) {
    final activeVehicles = widget.store.vehicles
        .where((vehicle) => vehicle.status == VehicleStatus.onTrip)
        .toList();

    if (activeVehicles.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDemoNotice(),
          const SizedBox(height: 16),
          const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text('No moving vehicles are reporting GPS positions.'),
            ),
          ),
        ],
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppTheme.mainBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: const Column(
          children: [
            Icon(Icons.local_shipping_outlined,
                size: 48, color: AppTheme.textSecondary),
            SizedBox(height: 12),
            Text(
              'No active vehicles to track yet.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text(
              'Register vehicles in the Vehicles tab to see live GPS telemetry.',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    final selectedVehicle = activeVehicles.firstWhere(
      (v) => v.id == _selectedVehicleId,
      orElse: () => activeVehicles.first,
    );
    final lastUpdate = selectedVehicle.lastLocationUpdate;
    final gpsIsStale =
        lastUpdate == null ||
        DateTime.now().difference(lastUpdate) > const Duration(minutes: 15);

    TripModel? activeTrip;
    for (final t in widget.store.trips) {
      if (t.vehicleId == selectedVehicle.id && t.status.isOngoing) {
        activeTrip = t;
        break;
      }
    }

    final isLive = widget.store.isRemote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isLive ? AppTheme.successGreenBg : AppTheme.warningOrangeBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppTheme.warningOrange.withValues(alpha: 0.35),
              color: (isLive ? AppTheme.successGreen : AppTheme.warningOrange)
                  .withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.satellite_alt,
                size: 18,
                color: AppTheme.warningOrange,
              ),
              SizedBox(width: 10),
                color: isLive ? AppTheme.successGreen : AppTheme.warningOrange,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isLive
                      ? 'LIVE SUPABASE REALTIME GPS: Tracking incoming driver coordinates and disposal geofence compliance.'
                      : 'DEMO MONITORING VIEW: Showing aligned Chengalpattu sample telemetry. Connect Supabase to track live Driver APK updates.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color:
                        isLive ? AppTheme.successGreen : AppTheme.warningOrange,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 980;
            final mapPanel = _MapPlaceholderPanel(
              vehicle: selectedVehicle,
              trip: activeTrip,
              disposalLocations: widget.store.disposalLocations,
              gpsIsStale: gpsIsStale,
            );
            final listPanel = _VehicleListPanel(
              vehicles: activeVehicles,
              selectedVehicleId: selectedVehicle.id,
              onSelect: (id) => setState(() => _selectedVehicleId = id),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: mapPanel),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: listPanel),
                ],
              );
            }
            return Column(
              children: [mapPanel, const SizedBox(height: 16), listPanel],
            );
          },
        ),
      ],
    );
  }
}

class _MapPlaceholderPanel extends StatelessWidget {
  const _MapPlaceholderPanel({
    required this.vehicle,
    required this.trip,
    required this.disposalLocations,
    required this.gpsIsStale,
  });

  final VehicleModel vehicle;
  final TripModel? trip;
  final List<DisposalLocationModel> disposalLocations;
  final bool gpsIsStale;

  @override
  Widget build(BuildContext context) {
    final progress = trip?.progressPercent ?? 0;
    final targetLocation = _findGeofenceTarget();
    final latitude = vehicle.lastKnownLat;
    final longitude = vehicle.lastKnownLng;
    final distanceMeters =
        targetLocation == null || latitude == null || longitude == null
        ? null
        : GeofenceUtils.distanceMeters(
            latitudeA: latitude,
            longitudeA: longitude,
            latitudeB: targetLocation.latitude,
            longitudeB: targetLocation.longitude,
          );
    final insideFence =
        targetLocation != null &&
        distanceMeters != null &&
        distanceMeters <= targetLocation.geofenceRadiusMeters;
    final pendingOutsideFence =
        trip?.status == TripStatus.disposalPending &&
        targetLocation != null &&
        distanceMeters != null &&
        !insideFence;
    final geofenceLabel = targetLocation == null
        ? 'No site fence'
        : distanceMeters == null
        ? 'GPS unavailable'
        : insideFence
        ? 'Inside site fence'
        : pendingOutsideFence
        ? 'Outside target fence'
        : 'En route';
    final geofenceTone = insideFence
        ? BadgeTone.success
        : pendingOutsideFence
        ? BadgeTone.critical
        : BadgeTone.warning;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.mainBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Selected Vehicle: ${vehicle.registrationNumber}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              StatusBadge(
                label: vehicle.status.label,
                tone: AppFormatters.vehicleStatusTone(vehicle.status),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Large Google Maps placeholder
          Container(
            height: 320,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.contentSectionBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.map_outlined,
                      size: 52,
                      color: AppTheme.primaryBlue,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Maraimalai Nagar & Nearby Service Zones',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Demo Coordinates: Lat ${vehicle.lastKnownLat?.toStringAsFixed(4) ?? 'N/A'}, '
                      'Lng ${vehicle.lastKnownLng?.toStringAsFixed(4) ?? 'N/A'}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Last updated: ${vehicle.lastLocationUpdate != null ? AppFormatters.formatDateTime(vehicle.lastLocationUpdate!) : 'Unavailable'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (gpsIsStale) ...[
                      const SizedBox(height: 8),
                      const StatusBadge(
                        label: 'Stale GPS — no update in 15+ minutes',
                        tone: BadgeTone.critical,
                      ),
                    ],
                    const SizedBox(height: 4),
                    const Text(
                      'Illustrative area only — not a live map or official boundary.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
          // Live OpenStreetMap View
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 320,
              width: double.infinity,
              child: Builder(
                builder: (context) {
                  final center = LatLng(
                    latitude ?? targetLocation?.latitude ?? 12.6921,
                    longitude ?? targetLocation?.longitude ?? 79.9760,
                  );
                  final targetLatLng = targetLocation == null
                      ? null
                      : LatLng(
                          targetLocation.latitude,
                          targetLocation.longitude,
                        );
                  return FlutterMap(
                    key: ValueKey('${vehicle.id}_${center.latitude}_${center.longitude}'),
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: 13.5,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.chengalpattu.sewage_admin',
                      ),
                      if (targetLatLng != null && targetLocation != null)
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: targetLatLng,
                              radius: targetLocation.geofenceRadiusMeters,
                              useRadiusInMeter: true,
                              color: Colors.green.withValues(alpha: 0.16),
                              borderColor: AppTheme.successGreen,
                              borderStrokeWidth: 2,
                            ),
                          ],
                        ),
                      if (latitude != null &&
                          longitude != null &&
                          targetLatLng != null)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: [
                                LatLng(latitude, longitude),
                                targetLatLng,
                              ],
                              color: AppTheme.primaryBlue,
                              strokeWidth: 3,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          if (latitude != null && longitude != null)
                            Marker(
                              point: LatLng(latitude, longitude),
                              width: 44,
                              height: 44,
                              child: const Tooltip(
                                message: 'Selected Vehicle',
                                child: CircleAvatar(
                                  backgroundColor: AppTheme.primaryBlue,
                                  child: Icon(
                                    Icons.local_shipping,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          if (targetLatLng != null)
                            Marker(
                              point: targetLatLng,
                              width: 36,
                              height: 36,
                              child: const Tooltip(
                                message: 'Authorized Disposal Site',
                                child: CircleAvatar(
                                  backgroundColor: AppTheme.successGreen,
                                  child: Icon(
                                    Icons.flag,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.contentSectionBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.radar, color: AppTheme.primaryBlue),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Disposal-site geofence',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      targetLocation == null
                          ? 'No operational disposal site configured.'
                          : '${targetLocation.name} • '
                                '${targetLocation.geofenceRadiusMeters.toInt()} m radius',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      distanceMeters == null
                          ? 'Vehicle position is unavailable.'
                          : '${distanceMeters.round()} m from site centre'
                                '${pendingOutsideFence ? ' • Disposal pending outside target fence' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        color: pendingOutsideFence
                            ? AppTheme.criticalRed
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                StatusBadge(label: geofenceLabel, tone: geofenceTone),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Selected Vehicle & Trip Telemetry Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.contentSectionBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 24,
                  runSpacing: 10,
                  children: [
                    _kv('Driver', vehicle.assignedDriverName ?? 'Unassigned'),
                    _kv('Current Trip ID', trip?.tripCode ?? 'No Active Trip'),
                    _kv('Collection Location', trip?.collectionLocation ?? '—'),
                    _kv('Destination', trip?.disposalLocationName ?? '—'),
                  ],
                ),
                if (trip != null) ...[
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Trip Progress: ${trip!.status.label}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$progress%',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress / 100,
                      minHeight: 8,
                      backgroundColor: Colors.white,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  DisposalLocationModel? _findGeofenceTarget() {
    final activeTrip = trip;
    if (activeTrip != null) {
      for (final location in disposalLocations) {
        if (location.id == activeTrip.disposalLocationId) return location;
      }
    }

    final operationalLocations = disposalLocations.where(
      (location) => location.isOperational,
    );
    if (operationalLocations.isEmpty) return null;

    final latitude = vehicle.lastKnownLat;
    final longitude = vehicle.lastKnownLng;
    if (latitude == null || longitude == null) {
      return operationalLocations.first;
    }

    DisposalLocationModel? nearest;
    var nearestDistance = double.infinity;
    for (final location in operationalLocations) {
      final distance = GeofenceUtils.distanceMeters(
        latitudeA: latitude,
        longitudeA: longitude,
        latitudeB: location.latitude,
        longitudeB: location.longitude,
      );
      if (distance < nearestDistance) {
        nearest = location;
        nearestDistance = distance;
      }
    }
    return nearest;
  }

  Widget _kv(String label, String val) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
      ),
      const SizedBox(height: 2),
      Text(
        val,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class _VehicleListPanel extends StatelessWidget {
  const _VehicleListPanel({
    required this.vehicles,
    required this.selectedVehicleId,
    required this.onSelect,
  });

  final List<VehicleModel> vehicles;
  final String selectedVehicleId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.mainBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Moving Vehicles (${vehicles.length})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 410,
            child: ListView.separated(
              itemCount: vehicles.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final v = vehicles[index];
                final selected = v.id == selectedVehicleId;
                return InkWell(
                  onTap: () => onSelect(v.id),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.primaryBlueLight
                          : AppTheme.contentSectionBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected
                            ? AppTheme.primaryBlue
                            : AppTheme.borderSubtle,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                v.registrationNumber,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                v.assignedDriverName ?? 'Unassigned',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: v.status.label,
                          tone: AppFormatters.vehicleStatusTone(v.status),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
