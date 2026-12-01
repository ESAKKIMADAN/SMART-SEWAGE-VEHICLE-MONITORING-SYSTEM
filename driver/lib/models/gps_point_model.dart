/// Live GPS coordinate sample captured during a driver shift or trip.
class GpsPointModel {
  const GpsPointModel({
    required this.panchayatId,
    this.tripId,
    required this.vehicleId,
    required this.driverId,
    required this.latitude,
    required this.longitude,
    required this.speedMps,
    required this.accuracyMeters,
    required this.heading,
    required this.recordedAt,
    this.isSimulated = false,
  });

  final String panchayatId;
  final String? tripId;
  final String vehicleId;
  final String driverId;
  final double latitude;
  final double longitude;
  final double speedMps;
  final double accuracyMeters;
  final double heading;
  final DateTime recordedAt;
  final bool isSimulated;

  double get speedKmh => speedMps * 3.6;

  factory GpsPointModel.fromJson(Map<String, dynamic> json) {
    return GpsPointModel(
      panchayatId: json['panchayat_id'] as String,
      tripId: json['trip_id'] as String?,
      vehicleId: json['vehicle_id'] as String,
      driverId: json['driver_id'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      speedMps: (json['speed_mps'] as num?)?.toDouble() ?? 0,
      accuracyMeters: (json['accuracy_meters'] as num?)?.toDouble() ?? 0,
      heading: (json['heading'] as num?)?.toDouble() ?? 0,
      recordedAt: DateTime.parse(json['recorded_at'] as String),
      isSimulated: json['is_simulated'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'panchayat_id': panchayatId,
        'trip_id': tripId,
        'vehicle_id': vehicleId,
        'driver_id': driverId,
        'latitude': latitude,
        'longitude': longitude,
        'speed_mps': speedMps,
        'accuracy_meters': accuracyMeters,
        'heading': heading,
        'is_simulated': isSimulated,
        'recorded_at': recordedAt.toIso8601String(),
      };
}
