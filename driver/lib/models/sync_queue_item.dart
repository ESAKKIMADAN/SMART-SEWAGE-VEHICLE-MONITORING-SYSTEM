/// Queued backend operation persisted locally for offline resilience.
enum SyncOperationType {
  tripUpdate,
  gpsLog,
  vehicleLocation,
  alertCreate,
}

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.type,
    required this.payload,
    required this.queuedAt,
    this.retryCount = 0,
  });

  final String id;
  final SyncOperationType type;
  final Map<String, dynamic> payload;
  final DateTime queuedAt;
  final int retryCount;

  SyncQueueItem incrementRetry() => SyncQueueItem(
        id: id,
        type: type,
        payload: payload,
        queuedAt: queuedAt,
        retryCount: retryCount + 1,
      );

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    return SyncQueueItem(
      id: json['id'] as String,
      type: SyncOperationType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => SyncOperationType.gpsLog,
      ),
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      queuedAt: DateTime.parse(json['queued_at'] as String),
      retryCount: (json['retry_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'payload': payload,
        'queued_at': queuedAt.toIso8601String(),
        'retry_count': retryCount,
      };
}
