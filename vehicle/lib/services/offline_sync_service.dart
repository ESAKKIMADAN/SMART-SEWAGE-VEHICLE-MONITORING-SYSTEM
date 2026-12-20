import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/alert_model.dart';
import '../models/gps_point_model.dart';
import '../models/sync_queue_item.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';
import 'driver_backend_repository.dart';

/// Persists failed backend mutations locally and replays them FIFO on reconnect.
class OfflineSyncService {
  OfflineSyncService(this._prefs);

  final SharedPreferences _prefs;

  static const String _queueKey = 'driver_offline_sync_queue_v1';

  List<SyncQueueItem> loadQueue() {
    final raw = _prefs.getString(_queueKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SyncQueueItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  int get pendingCount => loadQueue().length;

  Future<void> enqueue(SyncOperationType type, Map<String, dynamic> payload) async {
    final queue = loadQueue();
    if (type == SyncOperationType.gpsLog) {
      final tripId = payload['trip_id'];
      final recordedAt = payload['recorded_at'];
      final isDuplicate = queue.any(
        (item) =>
            item.type == SyncOperationType.gpsLog &&
            item.payload['trip_id'] == tripId &&
            item.payload['recorded_at'] == recordedAt,
      );
      if (isDuplicate) return;
    }
    queue.add(
      SyncQueueItem(
        id: '${DateTime.now().microsecondsSinceEpoch}_${queue.length}',
        type: type,
        payload: payload,
        queuedAt: DateTime.now(),
      ),
    );
    await _saveQueue(queue);
  }

  /// Attempts to flush every queued operation in order. Returns how many items
  /// succeeded and how many remain queued.
  Future<({int flushed, int remaining})> flush(
    DriverBackendRepository repository,
  ) async {
    final queue = loadQueue();
    if (queue.isEmpty) {
      return (flushed: 0, remaining: 0);
    }

    final remaining = <SyncQueueItem>[];
    var flushed = 0;

    for (final item in queue) {
      try {
        await _replayItem(repository, item);
        flushed++;
      } catch (_) {
        remaining.add(item.incrementRetry());
      }
    }

    await _saveQueue(remaining);
    return (flushed: flushed, remaining: remaining.length);
  }

  Future<void> clearQueue() async {
    await _prefs.remove(_queueKey);
  }

  Future<void> _saveQueue(List<SyncQueueItem> queue) async {
    await _prefs.setString(
      _queueKey,
      jsonEncode(queue.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _replayItem(
    DriverBackendRepository repository,
    SyncQueueItem item,
  ) async {
    switch (item.type) {
      case SyncOperationType.tripUpdate:
        await repository.updateTrip(TripModel.fromJson(item.payload));
      case SyncOperationType.gpsLog:
        await repository.insertGpsLog(GpsPointModel.fromJson(item.payload));
      case SyncOperationType.vehicleLocation:
        await repository.updateVehicleLocation(
          vehicleId: item.payload['vehicle_id'] as String,
          latitude: (item.payload['latitude'] as num).toDouble(),
          longitude: (item.payload['longitude'] as num).toDouble(),
          updatedAt: DateTime.parse(item.payload['updated_at'] as String),
          status: item.payload['status'] != null
              ? VehicleStatus.fromName(item.payload['status'] as String)
              : null,
        );
      case SyncOperationType.alertCreate:
        await repository.createAlert(AlertModel.fromJson(item.payload));
    }
  }
}
