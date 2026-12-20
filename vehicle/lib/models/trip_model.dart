/// Developer 2 Trip lifecycle stages:
/// JOURNEY_STARTED > AT_PICKUP > LOADING > PICKUP_COMPLETED >
/// EN_ROUTE_TO_FSTP > AT_FSTP > PAYMENT_PENDING > PAYMENT_SUCCESS > COMPLETED.
enum TripStatus {
  journeyStarted('JOURNEY_STARTED', 'Journey Started'),
  atPickup('AT_PICKUP', 'At Pickup'),
  loading('LOADING', 'Loading'),
  pickupCompleted('PICKUP_COMPLETED', 'Pickup Completed'),
  enRouteToFstp('EN_ROUTE_TO_FSTP', 'En Route to FSTP'),
  atFstp('AT_FSTP', 'At FSTP Gate'),
  paymentPending('PAYMENT_PENDING', 'Payment Pending'),
  paymentSuccess('PAYMENT_SUCCESS', 'Payment Paid'),
  paymentFailed('PAYMENT_FAILED', 'Payment Failed'),
  completed('COMPLETED', 'Completed');

  const TripStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  bool get isOngoing => this != TripStatus.completed;

  static TripStatus fromName(String? value) {
    if (value == null) return TripStatus.journeyStarted;
    final normalized = value.trim().toUpperCase();
    for (final s in TripStatus.values) {
      if (s.dbValue == normalized || s.name.toUpperCase() == normalized) {
        return s;
      }
    }
    return TripStatus.journeyStarted;
  }
}

/// Trip entity for the Driver Mobile App.
class TripModel {
  const TripModel({
    required this.id,
    required this.panchayatId,
    required this.tripCode,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.driverId,
    required this.driverName,
    required this.collectionAddress,
    required this.customerPhone,
    required this.disposalLocationId,
    required this.disposalLocationName,
    required this.scheduledAt,
    this.startedAt,
    this.completedAt,
    required this.status,
    this.amount = 0,
    this.paymentStatus = 'Pending',
  });

  final String id;
  final String panchayatId;
  final String tripCode;
  final String vehicleId;
  final String vehicleNumber;
  final String driverId;
  final String driverName;
  final String collectionAddress;
  final String customerPhone;
  final String disposalLocationId;
  final String disposalLocationName;
  final DateTime scheduledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final TripStatus status;
  final double amount;
  final String paymentStatus;

  bool get isPaid =>
      status == TripStatus.paymentSuccess ||
      paymentStatus.toLowerCase() == 'paid';

  TripModel copyWith({
    String? id,
    String? panchayatId,
    String? tripCode,
    String? vehicleId,
    String? vehicleNumber,
    String? driverId,
    String? driverName,
    String? collectionAddress,
    String? customerPhone,
    String? disposalLocationId,
    String? disposalLocationName,
    DateTime? scheduledAt,
    DateTime? startedAt,
    DateTime? completedAt,
    TripStatus? status,
    double? amount,
    String? paymentStatus,
  }) {
    return TripModel(
      id: id ?? this.id,
      panchayatId: panchayatId ?? this.panchayatId,
      tripCode: tripCode ?? this.tripCode,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      collectionAddress: collectionAddress ?? this.collectionAddress,
      customerPhone: customerPhone ?? this.customerPhone,
      disposalLocationId: disposalLocationId ?? this.disposalLocationId,
      disposalLocationName: disposalLocationName ?? this.disposalLocationName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
    );
  }

  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      id: json['id'] as String,
      panchayatId: (json['panchayat_id'] as String?) ?? '',
      tripCode: (json['trip_code'] as String?) ?? '',
      vehicleId: (json['vehicle_id'] as String?) ?? '',
      vehicleNumber: (json['vehicle_number'] as String?) ?? '',
      driverId: (json['driver_id'] as String?) ?? '',
      driverName: (json['driver_name'] as String?) ?? '',
      collectionAddress: (json['collection_location'] as String?) ?? '',
      customerPhone: (json['customer_phone'] as String?) ?? '',
      disposalLocationId: (json['disposal_location_id'] as String?) ?? '',
      disposalLocationName: (json['disposal_location_name'] as String?) ?? '',
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.parse(json['scheduled_at'] as String)
          : DateTime.now(),
      startedAt: json['started_at'] != null
          ? DateTime.tryParse(json['started_at'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'] as String)
          : null,
      status: TripStatus.fromName(json['status'] as String?),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paymentStatus: (json['payment_status'] as String?) ?? 'Pending',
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
        'collection_location': collectionAddress,
        'customer_phone': customerPhone,
        'disposal_location_id': disposalLocationId,
        'disposal_location_name': disposalLocationName,
        'scheduled_at': scheduledAt.toIso8601String(),
        'started_at': startedAt?.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
        'status': status.dbValue,
        'amount': amount,
        'payment_status': paymentStatus,
      };
}
