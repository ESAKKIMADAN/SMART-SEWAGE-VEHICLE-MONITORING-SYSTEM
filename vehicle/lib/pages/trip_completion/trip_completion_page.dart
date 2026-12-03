import 'package:flutter/material.dart';

import '../../app.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Page 3: Clean Old Logs view with black text & logo-green verified badge.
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
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${s.oldLogsTitle} (${oldTrips.length})',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: DriverApp.blackText,
                  ),
            ),
          ),
          if (oldTrips.isEmpty)
            SectionCard(title: s.oldLogsTitle, child: Text(s.noOldLogs))
          else
            ...oldTrips.map((trip) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              trip.tripCode,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: DriverApp.blackText,
                              ),
                            ),
                          ),
                          if (trip.mlVerified)
                            StatusChip(
                              label: s.verifiedBadge,
                              color: DriverApp.logoGreen,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.customerPlace,
                                  style: const TextStyle(
                                    color: DriverApp.subtleLabel,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  trip.collectionLocation,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: DriverApp.blackText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.releasePlace,
                                  style: const TextStyle(
                                    color: DriverApp.subtleLabel,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  trip.disposalLocationName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: DriverApp.blackText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (trip.startLat != null && trip.startLng != null)
                        KeyValueRow(
                          label: s.startedFrom,
                          value:
                              '${trip.startLat!.toStringAsFixed(4)}, ${trip.startLng!.toStringAsFixed(4)}',
                        ),
                      KeyValueRow(
                        label: s.completedAt,
                        value: formatDateTime(trip.completedAt),
                      ),
                    ],
                  ),
                ),
              );
            }),
          if (store.alerts.isNotEmpty)
            SectionCard(
              title: '${s.reportProblemButton} (${store.alerts.length})',
              child: Column(
                children: store.alerts.map((alert) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      s.alertTypeLabel(alert.type),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: DriverApp.blackText,
                      ),
                    ),
                    subtitle: Text(
                      '${alert.message}\n${formatDateTime(alert.createdAt)}',
                    ),
                    trailing: StatusChip(
                      label: alert.isResolved
                          ? s.t('Solved', 'தீர்க்கப்பட்டது')
                          : s.t('Sent', 'அனுப்பப்பட்டது'),
                      color: alert.isResolved
                          ? DriverApp.logoGreen
                          : Colors.orange.shade800,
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
