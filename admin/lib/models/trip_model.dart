/// 7-stage trip lifecycle status.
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
}

/// Disposal verification status for uploaded trip photographs.
enum DisposalVerificationStatus {
  pending('Pending Verification'),
  approved('Approved'),
  rejected('Rejected');

  const DisposalVerificationStatus(this.label);
  final String label;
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
    required this.disposalLocationId,
    required this.disposalLocationName,
    required this.scheduledAt,
    this.startedAt,
    this.completedAt,
    required this.status,
    required this.instructions,
    this.progressPercent = 0,
    this.samplePhotoTitle,
    this.photoTimestamp,
    this.photoLat,
    this.photoLng,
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
  final String disposalLocationId;
  final String disposalLocationName;
  final DateTime scheduledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final TripStatus status;
  final String instructions;
  final int progressPercent;

  // Disposal verification fields (demonstration data until Supabase Storage/GPS)
  final String? samplePhotoTitle;
  final DateTime? photoTimestamp;
  final double? photoLat;
  final double? photoLng;
  final DisposalVerificationStatus verificationStatus;
  final String verificationRemarks;

  bool get hasDisposalPhoto => samplePhotoTitle != null;

  TripModel copyWith({
    String? id,
    String? panchayatId,
    String? tripCode,
    String? vehicleId,
    String? vehicleNumber,
    String? driverId,
    String? driverName,
    String? collectionLocation,
    String? disposalLocationId,
    String? disposalLocationName,
    DateTime? scheduledAt,
    DateTime? startedAt,
    DateTime? completedAt,
    TripStatus? status,
    String? instructions,
    int? progressPercent,
    String? samplePhotoTitle,
    DateTime? photoTimestamp,
    double? photoLat,
    double? photoLng,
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
      disposalLocationId: disposalLocationId ?? this.disposalLocationId,
      disposalLocationName: disposalLocationName ?? this.disposalLocationName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      instructions: instructions ?? this.instructions,
      progressPercent: progressPercent ?? this.progressPercent,
      samplePhotoTitle: samplePhotoTitle ?? this.samplePhotoTitle,
      photoTimestamp: photoTimestamp ?? this.photoTimestamp,
      photoLat: photoLat ?? this.photoLat,
      photoLng: photoLng ?? this.photoLng,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verificationRemarks: verificationRemarks ?? this.verificationRemarks,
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
        'disposal_location_id': disposalLocationId,
        'disposal_location_name': disposalLocationName,
        'scheduled_at': scheduledAt.toIso8601String(),
        'started_at': startedAt?.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
        'status': status.name,
        'instructions': instructions,
        'progress_percent': progressPercent,
        'verification_status': verificationStatus.name,
        'verification_remarks': verificationRemarks,
      };
}
