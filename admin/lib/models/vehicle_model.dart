/// Operational statuses for sewage collection vehicles.
enum VehicleStatus {
  available('Available'),
  assigned('Assigned'),
  onTrip('On Trip'),
  maintenance('Maintenance'),
  inactive('Inactive');

  const VehicleStatus(this.label);
  final String label;

  static VehicleStatus fromName(String? value) {
    return VehicleStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VehicleStatus.available,
    );
  }
}

/// Vehicle entity scoped by [panchayatId] for multi-Panchayat / RLS readiness.
class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.panchayatId,
    required this.registrationNumber,
    required this.vehicleType,
    required this.capacityLitres,
    required this.ownerId,
    required this.ownerName,
    this.ownerPhone = '',
    this.ownerEmail = '',
    this.ownerAddress = '',
    this.driverName = '',
    this.driverPhone = '',
    this.parkingLocation = '',
    this.assignedDriverId,
    this.assignedDriverName,
    required this.insuranceExpiry,
    required this.fitnessExpiry,
    required this.status,
    this.lastKnownLat,
    this.lastKnownLng,
    this.lastLocationUpdate,
    this.loginEnabled = true,
    this.passwordResetRequired = false,
  });

  final String id;
  final String panchayatId;
  final String registrationNumber;
  final String vehicleType;
  final int capacityLitres;
  final String ownerId;
  final String ownerName;
  final String ownerPhone;
  final String ownerEmail;
  final String ownerAddress;
  final String driverName;
  final String driverPhone;
  final String parkingLocation;
  final String? assignedDriverId;
  final String? assignedDriverName;
  final DateTime insuranceExpiry;
  final DateTime fitnessExpiry;
  final VehicleStatus status;
  final double? lastKnownLat;
  final double? lastKnownLng;
  final DateTime? lastLocationUpdate;
  final bool loginEnabled;
  final bool passwordResetRequired;

  bool get isAvailableForTrip =>
      status == VehicleStatus.available || status == VehicleStatus.assigned;

  VehicleModel copyWith({
    String? id,
    String? panchayatId,
    String? registrationNumber,
    String? vehicleType,
    int? capacityLitres,
    String? ownerId,
    String? ownerName,
    String? ownerPhone,
    String? ownerEmail,
    String? ownerAddress,
    String? driverName,
    String? driverPhone,
    String? parkingLocation,
    String? assignedDriverId,
    bool clearAssignedDriver = false,
    String? assignedDriverName,
    DateTime? insuranceExpiry,
    DateTime? fitnessExpiry,
    VehicleStatus? status,
    double? lastKnownLat,
    double? lastKnownLng,
    DateTime? lastLocationUpdate,
    bool? loginEnabled,
    bool? passwordResetRequired,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      panchayatId: panchayatId ?? this.panchayatId,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      capacityLitres: capacityLitres ?? this.capacityLitres,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      ownerAddress: ownerAddress ?? this.ownerAddress,
      driverName: driverName ?? this.driverName,
      driverPhone: driverPhone ?? this.driverPhone,
      parkingLocation: parkingLocation ?? this.parkingLocation,
      assignedDriverId: clearAssignedDriver
          ? null
          : (assignedDriverId ?? this.assignedDriverId),
      assignedDriverName: clearAssignedDriver
          ? null
          : (assignedDriverName ?? this.assignedDriverName),
      insuranceExpiry: insuranceExpiry ?? this.insuranceExpiry,
      fitnessExpiry: fitnessExpiry ?? this.fitnessExpiry,
      status: status ?? this.status,
      lastKnownLat: lastKnownLat ?? this.lastKnownLat,
      lastKnownLng: lastKnownLng ?? this.lastKnownLng,
      lastLocationUpdate: lastLocationUpdate ?? this.lastLocationUpdate,
      loginEnabled: loginEnabled ?? this.loginEnabled,
      passwordResetRequired:
          passwordResetRequired ?? this.passwordResetRequired,
    );
  }

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'] as String,
      panchayatId: json['panchayat_id'] as String,
      registrationNumber: json['registration_number'] as String,
      vehicleType: json['vehicle_type'] as String? ?? 'Vacuum Suction Tanker',
      capacityLitres: (json['capacity_litres'] as num?)?.toInt() ?? 5000,
      ownerId: json['owner_id'] as String? ?? '',
      ownerName: json['owner_name'] as String? ?? '',
      ownerPhone: json['owner_phone'] as String? ?? '',
      ownerEmail: json['owner_email'] as String? ?? '',
      ownerAddress: json['owner_address'] as String? ?? '',
      driverName: json['driver_name'] as String? ??
          (json['assigned_driver_name'] as String? ?? ''),
      driverPhone: json['driver_phone'] as String? ?? '',
      parkingLocation: json['parking_location'] as String? ?? '',
      assignedDriverId: json['assigned_driver_id'] as String?,
      assignedDriverName: json['assigned_driver_name'] as String?,
      insuranceExpiry: json['insurance_expiry'] != null
          ? DateTime.parse(json['insurance_expiry'] as String)
          : DateTime.now().add(const Duration(days: 90)),
      fitnessExpiry: json['fitness_expiry'] != null
          ? DateTime.parse(json['fitness_expiry'] as String)
          : DateTime.now().add(const Duration(days: 90)),
      status: VehicleStatus.fromName(json['status'] as String?),
      lastKnownLat: (json['last_known_lat'] as num?)?.toDouble(),
      lastKnownLng: (json['last_known_lng'] as num?)?.toDouble(),
      lastLocationUpdate: json['last_location_update'] != null
          ? DateTime.parse(json['last_location_update'] as String)
          : null,
      loginEnabled: json['login_enabled'] as bool? ?? true,
      passwordResetRequired: json['password_reset_required'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'panchayat_id': panchayatId,
        'registration_number': registrationNumber,
        'vehicle_type': vehicleType,
        'capacity_litres': capacityLitres,
        'owner_id': ownerId,
        'owner_name': ownerName,
        'owner_phone': ownerPhone,
        'owner_email': ownerEmail,
        'owner_address': ownerAddress,
        'driver_name': driverName,
        'driver_phone': driverPhone,
        'parking_location': parkingLocation,
        'assigned_driver_id': assignedDriverId,
        'assigned_driver_name': assignedDriverName,
        'insurance_expiry': insuranceExpiry.toIso8601String(),
        'fitness_expiry': fitnessExpiry.toIso8601String(),
        'status': status.name,
        'last_known_lat': lastKnownLat,
        'last_known_lng': lastKnownLng,
        'last_location_update': lastLocationUpdate?.toIso8601String(),
        'login_enabled': loginEnabled,
        'password_reset_required': passwordResetRequired,
      };
}
