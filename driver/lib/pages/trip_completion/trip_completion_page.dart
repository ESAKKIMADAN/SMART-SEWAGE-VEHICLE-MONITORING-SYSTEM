import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Page 3: Old Logs showing completed trips, ML photo proof, and reported issues.
class TripCompletionPage extends StatelessWidget {
  const TripCompletionPage({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final oldTrips = store.completedTrips;

    return RefreshIndicator(
      onRefresh: store.refreshData,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(
            title: '${s.oldLogsTitle} (${oldTrips.length})',
            child: oldTrips.isEmpty
                ? Text(s.noOldLogs)
                : Column(
                    children: oldTrips.map((trip) {
                      return Card(
                        elevation: 0,
                        color: Colors.grey.shade50,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      trip.tripCode,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (trip.mlVerified)
                                    StatusChip(
                                      label: s.verifiedBadge,
                                      color: Colors.green,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (trip.startLat != null &&
                                  trip.startLng != null)
                                KeyValueRow(
                                  label: s.startedFrom,
                                  value:
                                      '${trip.startLat!.toStringAsFixed(5)}, ${trip.startLng!.toStringAsFixed(5)}',
                                ),
                              KeyValueRow(
                                label: s.customerPlace,
                                value: trip.collectionLocation,
                              ),
                              KeyValueRow(
                                label: s.releasePlace,
                                value: trip.disposalLocationName,
                              ),
                              KeyValueRow(
                                label: s.completedAt,
                                value: formatDateTime(trip.completedAt),
                              ),
                              if (trip.mlLabels.isNotEmpty)
                                KeyValueRow(
                                  label: 'ML',
                                  value: trip.mlLabels,
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          if (store.alerts.isNotEmpty)
            SectionCard(
              title: '${s.reportProblemButton} (${store.alerts.length})',
              child: Column(
                children: store.alerts.map((alert) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      s.alertTypeLabel(alert.type),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${alert.message}\n${formatDateTime(alert.createdAt)}',
                    ),
                    trailing: StatusChip(
                      label: alert.isResolved
                          ? s.t('Solved', 'தீர்க்கப்பட்டது')
                          : s.t('Sent', 'அனுப்பப்பட்டது'),
                      color: alert.isResolved ? Colors.green : Colors.orange,
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
