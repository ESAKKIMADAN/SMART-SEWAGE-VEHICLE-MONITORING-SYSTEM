import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/panchayat_admin_store.dart';
import '../../widgets/status_badge.dart';

/// Live Vehicle Monitoring dashboard (uses local demonstration coordinates only).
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
        .where((v) =>
            v.status == VehicleStatus.onTrip ||
            v.status == VehicleStatus.assigned ||
            v.status == VehicleStatus.available)
        .toList();

    final selectedVehicle = activeVehicles.firstWhere(
      (v) => v.id == _selectedVehicleId,
      orElse: () => activeVehicles.first,
    );

    TripModel? activeTrip;
    for (final t in widget.store.trips) {
      if (t.vehicleId == selectedVehicle.id && t.status.isOngoing) {
        activeTrip = t;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.warningOrangeBg,
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: AppTheme.warningOrange.withValues(alpha: 0.35)),
          ),
          child: const Row(
            children: [
              Icon(Icons.satellite_alt,
                  size: 18, color: AppTheme.warningOrange),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'SIMULATED MONITORING VIEW: Coordinates and telemetry shown below are local demonstration data, not live GPS tracking. Ready for Supabase Realtime + Google Maps integration.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.warningOrange,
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
              children: [
                mapPanel,
                const SizedBox(height: 16),
                listPanel,
              ],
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
  });

  final VehicleModel vehicle;
  final TripModel? trip;

  @override
  Widget build(BuildContext context) {
    final progress = trip?.progressPercent ?? 0;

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
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
                    const Icon(Icons.map_outlined,
                        size: 52, color: AppTheme.primaryBlue),
                    const SizedBox(height: 10),
                    const Text(
                      'Google Maps Live Fleet Canvas (Placeholder)',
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
                      'Last Sample Update: ${vehicle.lastLocationUpdate != null ? AppFormatters.formatDateTime(vehicle.lastLocationUpdate!) : 'N/A'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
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
                    _kv('Collection Location',
                        trip?.collectionLocation ?? '—'),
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
                            fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '$progress%',
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700),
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
                          AppTheme.primaryBlue),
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

  Widget _kv(String label, String val) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11.5, color: AppTheme.textSecondary)),
          const SizedBox(height: 2),
          Text(val,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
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
            'Active Fleet (${vehicles.length})',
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
                              Text(v.registrationNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13)),
                              const SizedBox(height: 2),
                              Text(
                                v.assignedDriverName ?? 'Unassigned',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary),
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
