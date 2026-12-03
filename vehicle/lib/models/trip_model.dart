/// 7-stage trip lifecycle status aligned with Admin and Super Admin.
enum TripStatus {
  assigned('Assigned'),
  started('Started'),
  collectionCompleted('Collection Completed'),
  inTransit('In Transit'),
  disposalPending('Disposal Pending'),
  completed('Completed'),
  cancelled('Cancelled');

  const TripStatus(this.label);
  final String label;

  bool get isOngoing =>
      this == TripStatus.assigned ||
      this == TripStatus.started ||
      this == TripStatus.collectionCompleted ||
      this == TripStatus.inTransit ||
      this == TripStatus.disposalPending;

  bool get isTrackingRequired =>
      this == TripStatus.started ||
      this == TripStatus.collectionCompleted ||
      this == TripStatus.inTransit ||
      this == TripStatus.disposalPending;

  static TripStatus fromName(String? value) {
    return TripStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TripStatus.assigned,
    );
  }
}

/// Disposal verification status for uploaded trip photographs.
enum DisposalVerificationStatus {
  pending('Pending Verification'),
  approved('Approved'),
  rejected('Rejected');

  const DisposalVerificationStatus(this.label);
  final String label;

  static DisposalVerificationStatus fromName(String? value) {
    return DisposalVerificationStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DisposalVerificationStatus.pending,
    );
  }
}

/// Sewage collection & disposal trip entity scoped by [panchayatId].
class TripModel {
  const TripModel({
    required this.id,
    required this.panchayatId,
    required this.tripCode,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.driverId,
    required this.driverName,
    required this.collectionLocation,
    this.collectionLat,
    this.collectionLng,
    this.collectionGeofenceMeters = 150,
    this.startLat,
    this.startLng,
    required this.disposalLocationId,
    required this.disposalLocationName,
    required this.scheduledAt,
    this.startedAt,
    this.completedAt,
    required this.status,
    required this.instructions,
    this.progressPercent = 0,
    this.samplePhotoTitle,
    this.disposalPhotoUrl,
    this.photoTimestamp,
    this.photoLat,
    this.photoLng,
    this.mlVerified = false,
    this.mlLabels = '',
    this.mlConfidence = 0,
    this.verificationStatus = DisposalVerificationStatus.pending,
    this.verificationRemarks = '',
  });

  final String id;
  final String panchayatId;
  final String tripCode;
  final String vehicleId;
  final String vehicleNumber;
  final String driverId;
  final String driverName;
  final String collectionLocation;
  final double? collectionLat;
  final double? collectionLng;
  final double collectionGeofenceMeters;
  final double? startLat;
  final double? startLng;
  final String disposalLocationId;
  final String disposalLocationName;
  final DateTime scheduledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final TripStatus status;
  final String instructions;
  final int progressPercent;
  final String? samplePhotoTitle;
  final String? disposalPhotoUrl;
  final DateTime? photoTimestamp;
  final double? photoLat;
  final double? photoLng;
  final bool mlVerified;
  final String mlLabels;
  final double mlConfidence;
  final DisposalVerificationStatus verificationStatus;
  final String verificationRemarks;

  bool get hasDisposalPhoto =>
      (samplePhotoTitle != null && samplePhotoTitle!.isNotEmpty) ||
      (disposalPhotoUrl != null && disposalPhotoUrl!.isNotEmpty);

  TripModel copyWith({
    String? id,
    String? panchayatId,
    String? tripCode,
    String? vehicleId,
    String? vehicleNumber,
    String? driverId,
    String? driverName,
    String? collectionLocation,
    double? collectionLat,
    double? collectionLng,
    double? collectionGeofenceMeters,
    double? startLat,
    double? startLng,
    String? disposalLocationId,
    String? disposalLocationName,
    DateTime? scheduledAt,
    DateTime? startedAt,
    DateTime? completedAt,
    TripStatus? status,
    String? instructions,
    int? progressPercent,
    String? samplePhotoTitle,
    String? disposalPhotoUrl,
    DateTime? photoTimestamp,
    double? photoLat,
    double? photoLng,
    bool? mlVerified,
    String? mlLabels,
    double? mlConfidence,
    DisposalVerificationStatus? verificationStatus,
    String? verificationRemarks,
  }) {
    return TripModel(
      id: id ?? this.id,
      panchayatId: panchayatId ?? this.panchayatId,
      tripCode: tripCode ?? this.tripCode,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      collectionLocation: collectionLocation ?? this.collectionLocation,
      collectionLat: collectionLat ?? this.collectionLat,
      collectionLng: collectionLng ?? this.collectionLng,
      collectionGeofenceMeters:
          collectionGeofenceMeters ?? this.collectionGeofenceMeters,
      startLat: startLat ?? this.startLat,
      startLng: startLng ?? this.startLng,
      disposalLocationId: disposalLocationId ?? this.disposalLocationId,
      disposalLocationName: disposalLocationName ?? this.disposalLocationName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      instructions: instructions ?? this.instructions,
      progressPercent: progressPercent ?? this.progressPercent,
      samplePhotoTitle: samplePhotoTitle ?? this.samplePhotoTitle,
      disposalPhotoUrl: disposalPhotoUrl ?? this.disposalPhotoUrl,
      photoTimestamp: photoTimestamp ?? this.photoTimestamp,
      photoLat: photoLat ?? this.photoLat,
      photoLng: photoLng ?? this.photoLng,
      mlVerified: mlVerified ?? this.mlVerified,
      mlLabels: mlLabels ?? this.mlLabels,
      mlConfidence: mlConfidence ?? this.mlConfidence,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verificationRemarks: verificationRemarks ?? this.verificationRemarks,
    );
  }

  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      id: json['id'] as String,
      panchayatId: json['panchayat_id'] as String,
      tripCode: json['trip_code'] as String,
      vehicleId: json['vehicle_id'] as String,
      vehicleNumber: json['vehicle_number'] as String,
      driverId: json['driver_id'] as String,
      driverName: json['driver_name'] as String,
      collectionLocation: json['collection_location'] as String,
      collectionLat: (json['collection_lat'] as num?)?.toDouble(),
      collectionLng: (json['collection_lng'] as num?)?.toDouble(),
      collectionGeofenceMeters:
          (json['collection_geofence_meters'] as num?)?.toDouble() ?? 150,
      startLat: (json['start_lat'] as num?)?.toDouble(),
      startLng: (json['start_lng'] as num?)?.toDouble(),
      disposalLocationId: json['disposal_location_id'] as String,
      disposalLocationName: json['disposal_location_name'] as String,
      scheduledAt: DateTime.parse(json['scheduled_at'] as String),
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      status: TripStatus.fromName(json['status'] as String?),
      instructions: json['instructions'] as String? ?? '',
      progressPercent: (json['progress_percent'] as num?)?.toInt() ?? 0,
      samplePhotoTitle: json['sample_photo_title'] as String?,
      disposalPhotoUrl: json['disposal_photo_url'] as String?,
      photoTimestamp: json['photo_timestamp'] != null
          ? DateTime.parse(json['photo_timestamp'] as String)
          : null,
      photoLat: (json['photo_lat'] as num?)?.toDouble(),
      photoLng: (json['photo_lng'] as num?)?.toDouble(),
      mlVerified: json['ml_verified'] as bool? ?? false,
      mlLabels: json['ml_labels'] as String? ?? '',
      mlConfidence: (json['ml_confidence'] as num?)?.toDouble() ?? 0,
      verificationStatus: DisposalVerificationStatus.fromName(
        json['verification_status'] as String?,
      ),
      verificationRemarks: json['verification_remarks'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'panchayat_id': panchayatId,
        'trip_code': tripCode,
        'vehicle_id': vehicleId,
        'vehicle_number': vehicleNumber,
        'driver_id': driverId,
        'driver_name': driverName,
        'collection_location': collectionLocation,
        'collection_lat': collectionLat,
        'collection_lng': collectionLng,
        'collection_geofence_meters': collectionGeofenceMeters,
        'start_lat': startLat,
        'start_lng': startLng,
        'disposal_location_id': disposalLocationId,
        'disposal_location_name': disposalLocationName,
        'scheduled_at': scheduledAt.toIso8601String(),
        'started_at': startedAt?.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
        'status': status.name,
        'instructions': instructions,
        'progress_percent': progressPercent,
        'sample_photo_title': samplePhotoTitle,
        'disposal_photo_url': disposalPhotoUrl,
        'photo_timestamp': photoTimestamp?.toIso8601String(),
        'photo_lat': photoLat,
        'photo_lng': photoLng,
        'ml_verified': mlVerified,
        'ml_labels': mlLabels,
        'ml_confidence': mlConfidence,
        'verification_status': verificationStatus.name,
        'verification_remarks': verificationRemarks,
      };
}
