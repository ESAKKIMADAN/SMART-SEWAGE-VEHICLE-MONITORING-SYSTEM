import 'package:flutter/material.dart';

import '../../app.dart';
import '../../models/trip_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Page 1: Clean scheduled works list with black text and logo-matched green CTA.
class VehicleTripPage extends StatelessWidget {
  const VehicleTripPage({
    super.key,
    required this.store,
    required this.onOpenMap,
  });

  final DriverStore store;
  final VoidCallback onOpenMap;

  int _stepFor(TripStatus status) {
    return switch (status) {
      TripStatus.assigned => 0,
      TripStatus.started => 0,
      TripStatus.collectionCompleted => 1,
      TripStatus.inTransit => 1,
      TripStatus.disposalPending => 2,
      TripStatus.completed => 3,
      TripStatus.cancelled => 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final works = store.scheduledTrips;

    return RefreshIndicator(
      onRefresh: store.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.scheduledWorks,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: DriverApp.blackText,
                        ),
                  ),
                ),
                IconButton(
                  tooltip: s.t('Refresh works', 'பணிகளைப் புதுப்பி'),
                  onPressed: store.isBusy ? null : store.refreshData,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          if (works.isEmpty)
            SectionCard(title: s.scheduledWorks, child: Text(s.noWorks))
          else
            ...works.map((trip) {
              final isStarted = trip.status != TripStatus.assigned;
              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.scheduledTime,
                                  style: const TextStyle(
                                    color: DriverApp.subtleLabel,
                                    fontSize: 11.5,
                                  ),
                                ),
                                Text(
                                  '${trip.tripCode} • ${formatDateTime(trip.scheduledAt)}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: DriverApp.blackText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(
                            label: s.tripStatusLabel(trip.status),
                            color: isStarted
                                ? DriverApp.logoGreen
                                : DriverApp.blackText,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      DottedTripStepper(currentStep: _stepFor(trip.status)),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _LightMetric(
                              label: s.customerPlace,
                              value: trip.collectionLocation,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _LightMetric(
                              label: s.releasePlace,
                              value: trip.disposalLocationName,
                            ),
                          ),
                        ],
                      ),
                      if (trip.instructions.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          trip.instructions,
                          style: const TextStyle(
                            color: DriverApp.subtleLabel,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isStarted
                                ? DriverApp.blackText
                                : DriverApp.logoGreen,
                          ),
                          onPressed: store.isBusy
                              ? null
                              : () async {
                                  store.selectTrip(trip.id);
                                  if (trip.status == TripStatus.assigned) {
                                    final ok = await store.startWorkTrip(trip);
                                    if (ok) onOpenMap();
                                  } else {
                                    onOpenMap();
                                  }
                                },
                          icon: Icon(
                            isStarted ? Icons.map : Icons.play_arrow,
                          ),
                          label: Text(
                            isStarted ? s.continueButton : s.startButton,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _LightMetric extends StatelessWidget {
  const _LightMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: DriverApp.subtleLabel,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: DriverApp.blackText,
          ),
        ),
      ],
    );
  }
}
