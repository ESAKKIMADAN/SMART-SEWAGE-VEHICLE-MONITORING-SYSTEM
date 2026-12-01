import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/trip_state_machine.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Feature 1: Simple driver view of assigned vehicle and today's trips.
class VehicleTripPage extends StatelessWidget {
  const VehicleTripPage({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final driver = store.driver;
    final vehicle = store.vehicle;
    final activeTrip = store.activeTrip;

    return RefreshIndicator(
      onRefresh: store.refreshData,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(
            title: s.myVehicle,
            trailing: vehicle == null
                ? null
                : StatusChip(
                    label: s.vehicleStatusLabel(vehicle.status),
                    color: _vehicleStatusColor(vehicle.status),
                  ),
            child: vehicle == null
                ? Text(s.noTrips)
                : Column(
                    children: [
                      KeyValueRow(
                        label: s.vehicleNumber,
                        value: vehicle.registrationNumber,
                      ),
                      KeyValueRow(
                        label: s.vehicleType,
                        value: vehicle.vehicleType,
                      ),
                      KeyValueRow(
                        label: s.capacity,
                        value: '${vehicle.capacityLitres} L',
                      ),
                      if (driver != null) ...[
                        KeyValueRow(label: s.driverName, value: driver.name),
                        KeyValueRow(label: s.mobile, value: driver.mobileNumber),
                      ],
                    ],
                  ),
          ),
          SectionCard(
            title: s.currentTrip,
            trailing: activeTrip == null
                ? null
                : StatusChip(
                    label: s.tripStatusLabel(activeTrip.status),
                    color: _tripStatusColor(activeTrip.status),
                  ),
            child: activeTrip == null
                ? Text(s.noTrips)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      KeyValueRow(
                        label: s.tripNumber,
                        value: activeTrip.tripCode,
                      ),
                      KeyValueRow(
                        label: s.pickupPlace,
                        value: activeTrip.collectionLocation,
                      ),
                      KeyValueRow(
                        label: s.dumpPlace,
                        value: activeTrip.disposalLocationName,
                      ),
                      KeyValueRow(
                        label: s.timeLabel,
                        value: formatDateTime(activeTrip.scheduledAt),
                      ),
                      if (activeTrip.instructions.isNotEmpty)
                        KeyValueRow(
                          label: s.notesLabel,
                          value: activeTrip.instructions,
                        ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: activeTrip.progressPercent / 100.0,
                        minHeight: 8,
                      ),
                      const SizedBox(height: 12),
                      _buildNextStageButton(activeTrip, s),
                    ],
                  ),
          ),
          SectionCard(
            title: '${s.allTrips} (${store.trips.length})',
            child: store.trips.isEmpty
                ? Text(s.noTrips)
                : Column(
                    children: store.trips.map((trip) {
                      final isSelected = trip.id == activeTrip?.id;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        selected: isSelected,
                        title: Text(
                          '${trip.tripCode} • ${trip.collectionLocation}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${trip.disposalLocationName} • ${s.tripStatusLabel(trip.status)}',
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: Colors.teal)
                            : TextButton(
                                onPressed: () => store.selectTrip(trip.id),
                                child: Text(s.selectTrip),
                              ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextStageButton(TripModel trip, AppStrings s) {
    final nextStage = TripStateMachine.nextStageFor(trip.status);
    if (nextStage == null) {
      return Text(
        s.tripStatusLabel(trip.status),
        style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.green),
      );
    }
    return SizedBox(
      height: 46,
      child: FilledButton.icon(
        onPressed:
            store.isBusy ? null : () => store.transitionTrip(trip, nextStage),
        icon: const Icon(Icons.arrow_forward),
        label: Text(
          s.actionLabelForNextStage(nextStage),
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
  }

  Color _vehicleStatusColor(VehicleStatus status) {
    return switch (status) {
      VehicleStatus.available => Colors.green,
      VehicleStatus.assigned => Colors.blue,
      VehicleStatus.onTrip => Colors.teal,
      VehicleStatus.maintenance => Colors.orange,
      VehicleStatus.inactive => Colors.grey,
    };
  }

  Color _tripStatusColor(TripStatus status) {
    return switch (status) {
      TripStatus.assigned => Colors.blue,
      TripStatus.started => Colors.teal,
      TripStatus.collectionCompleted => Colors.indigo,
      TripStatus.inTransit => Colors.deepPurple,
      TripStatus.disposalPending => Colors.orange,
      TripStatus.completed => Colors.green,
      TripStatus.cancelled => Colors.red,
    };
  }
}
