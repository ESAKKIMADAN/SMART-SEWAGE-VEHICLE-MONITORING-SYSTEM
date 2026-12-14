/// Employment status of a sewage vehicle driver.
enum DriverEmploymentStatus {
  active('Active'),
  onLeave('On Leave'),
  suspended('Suspended'),
  inactive('Inactive');

  const DriverEmploymentStatus(this.label);
  final String label;

  static DriverEmploymentStatus fromName(String? value) {
    return DriverEmploymentStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DriverEmploymentStatus.active,
    );
  }
}

/// Driver entity scoped by [panchayatId].
class DriverModel {
  const DriverModel({
    required this.id,
    this.authUserId,
    required this.panchayatId,
    required this.name,
    required this.mobileNumber,
    required this.email,
    required this.licenceNumber,
    required this.licenceExpiry,
    this.loginPin,
    this.assignedVehicleId,
    this.assignedVehicleNumber,
    required this.employmentStatus,
  });

  final String id;
  final String? authUserId;
  final String panchayatId;
  final String name;
  final String mobileNumber;
  final String email;
  final String licenceNumber;
  final DateTime licenceExpiry;
  final String? loginPin;
  final String? assignedVehicleId;
  final String? assignedVehicleNumber;
  final DriverEmploymentStatus employmentStatus;

  bool get isActiveForAssignment =>
      employmentStatus == DriverEmploymentStatus.active;

  DriverModel copyWith({
    String? id,
    String? authUserId,
    String? panchayatId,
    String? name,
    String? mobileNumber,
    String? email,
    String? licenceNumber,
    DateTime? licenceExpiry,
    String? loginPin,
    String? assignedVehicleId,
    String? assignedVehicleNumber,
    bool clearAssignedVehicle = false,
    DriverEmploymentStatus? employmentStatus,
  }) {
    return DriverModel(
      id: id ?? this.id,
      authUserId: authUserId ?? this.authUserId,
      panchayatId: panchayatId ?? this.panchayatId,
      name: name ?? this.name,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      licenceNumber: licenceNumber ?? this.licenceNumber,
      licenceExpiry: licenceExpiry ?? this.licenceExpiry,
      loginPin: loginPin ?? this.loginPin,
      assignedVehicleId: clearAssignedVehicle
          ? null
          : (assignedVehicleId ?? this.assignedVehicleId),
      assignedVehicleNumber: clearAssignedVehicle
          ? null
          : (assignedVehicleNumber ?? this.assignedVehicleNumber),
      employmentStatus: employmentStatus ?? this.employmentStatus,
    );
  }

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: json['id'] as String,
      authUserId: json['auth_user_id'] as String?,
      panchayatId: json['panchayat_id'] as String,
      name: json['name'] as String,
      mobileNumber: json['mobile_number'] as String? ?? '',
      email: json['email'] as String? ?? '',
      licenceNumber: json['licence_number'] as String? ?? '',
      licenceExpiry: json['licence_expiry'] != null
          ? DateTime.parse(json['licence_expiry'] as String)
          : DateTime.now().add(const Duration(days: 365)),
      loginPin: json['login_pin'] as String?,
      assignedVehicleId: json['assigned_vehicle_id'] as String?,
      assignedVehicleNumber: json['assigned_vehicle_number'] as String?,
      employmentStatus: DriverEmploymentStatus.fromName(
        json['employment_status'] as String?,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'auth_user_id': authUserId,
        'panchayat_id': panchayatId,
        'name': name,
        'mobile_number': mobileNumber,
        'email': email,
        'licence_number': licenceNumber,
        'licence_expiry': licenceExpiry.toIso8601String(),
        'login_pin': loginPin,
        'assigned_vehicle_id': assignedVehicleId,
        'assigned_vehicle_number': assignedVehicleNumber,
        'employment_status': employmentStatus.name,
      };
}
