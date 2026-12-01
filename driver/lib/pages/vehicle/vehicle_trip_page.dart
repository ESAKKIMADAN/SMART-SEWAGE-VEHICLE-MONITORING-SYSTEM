import 'package:flutter/material.dart';

import '../../models/trip_model.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Page 1: Shows scheduled works, times, and a Start button that starts the
/// trip and navigates straight to the Map / Route page.
class VehicleTripPage extends StatelessWidget {
  const VehicleTripPage({
    super.key,
    required this.store,
    required this.onOpenMap,
  });

  final DriverStore store;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final works = store.scheduledTrips;

    return RefreshIndicator(
      onRefresh: store.refreshData,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (works.isEmpty)
            SectionCard(title: s.scheduledWorks, child: Text(s.noWorks))
          else
            ...works.map((trip) {
              final isStarted = trip.status != TripStatus.assigned;
              return SectionCard(
                title: '${trip.tripCode} • ${formatDateTime(trip.scheduledAt)}',
                trailing: StatusChip(
                  label: s.tripStatusLabel(trip.status),
                  color: isStarted ? Colors.teal : Colors.blue,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyValueRow(
                      label: s.scheduledTime,
                      value: formatDateTime(trip.scheduledAt),
                    ),
                    KeyValueRow(
                      label: s.customerPlace,
                      value: trip.collectionLocation,
                    ),
                    KeyValueRow(
                      label: s.releasePlace,
                      value: trip.disposalLocationName,
                    ),
                    if (trip.instructions.isNotEmpty)
                      KeyValueRow(
                        label: s.t('Note', 'குறிப்பு'),
                        value: trip.instructions,
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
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
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
