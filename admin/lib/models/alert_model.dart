/// Supported alert categories in the Smart Sewage Vehicle Monitoring System.
enum AlertType {
  unexpectedStoppage('Unexpected Vehicle Stoppage'),
  unauthorisedDisposal('Unauthorised Disposal Attempt'),
  tripDelay('Trip Delay'),
  missingDisposalPhoto('Missing Disposal Photograph'),
  gpsSignalLoss('GPS Signal Loss'),
  paymentPending('Payment Pending or Failed'),
  maintenanceReminder('Vehicle Maintenance Reminder'),
  unusualDeviation('Unusual Trip Deviation');

  const AlertType(this.label);
  final String label;

  static AlertType fromName(String? value) {
    return AlertType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AlertType.unexpectedStoppage,
    );
  }
}

/// Severity classification for alerts.
enum AlertSeverity {
  critical('Critical'),
  warning('Warning'),
  information('Information');

  const AlertSeverity(this.label);
  final String label;

  static AlertSeverity fromName(String? value) {
    return AlertSeverity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AlertSeverity.warning,
    );
  }
}

/// Alert entity scoped by [panchayatId].
class AlertModel {
  const AlertModel({
    required this.id,
    required this.panchayatId,
    required this.type,
    required this.severity,
    required this.vehicleNumber,
    this.tripCode,
    required this.driverName,
    required this.message,
    this.latitude,
    this.longitude,
    required this.createdAt,
    this.isResolved = false,
    this.resolutionRemarks = '',
    this.resolvedAt,
  });

  final String id;
  final String panchayatId;
  final AlertType type;
  final AlertSeverity severity;
  final String vehicleNumber;
  final String? tripCode;
  final String driverName;
  final String message;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;
  final bool isResolved;
  final String resolutionRemarks;
  final DateTime? resolvedAt;

  AlertModel copyWith({
    String? id,
    String? panchayatId,
    AlertType? type,
    AlertSeverity? severity,
    String? vehicleNumber,
    String? tripCode,
    String? driverName,
    String? message,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    bool? isResolved,
    String? resolutionRemarks,
    DateTime? resolvedAt,
  }) {
    return AlertModel(
      id: id ?? this.id,
      panchayatId: panchayatId ?? this.panchayatId,
      type: type ?? this.type,
      severity: severity ?? this.severity,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      tripCode: tripCode ?? this.tripCode,
      driverName: driverName ?? this.driverName,
      message: message ?? this.message,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      isResolved: isResolved ?? this.isResolved,
      resolutionRemarks: resolutionRemarks ?? this.resolutionRemarks,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['id'] as String,
      panchayatId: json['panchayat_id'] as String,
      type: AlertType.fromName(json['type'] as String?),
      severity: AlertSeverity.fromName(json['severity'] as String?),
      vehicleNumber: json['vehicle_number'] as String,
      tripCode: json['trip_code'] as String?,
      driverName: json['driver_name'] as String,
      message: json['message'] as String,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
      isResolved: json['is_resolved'] as bool? ?? false,
      resolutionRemarks: json['resolution_remarks'] as String? ?? '',
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'panchayat_id': panchayatId,
        'type': type.name,
        'severity': severity.name,
        'vehicle_number': vehicleNumber,
        'trip_code': tripCode,
        'driver_name': driverName,
        'message': message,
        'latitude': latitude,
        'longitude': longitude,
        'created_at': createdAt.toIso8601String(),
        'is_resolved': isResolved,
        'resolution_remarks': resolutionRemarks,
        'resolved_at': resolvedAt?.toIso8601String(),
      };
}
