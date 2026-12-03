/// Employment status of a sewage vehicle driver.
enum DriverEmploymentStatus {
  active('Active'),
  onLeave('On Leave'),
  suspended('Suspended'),
  inactive('Inactive');

  const DriverEmploymentStatus(this.label);
  final String label;
}

/// Driver entity scoped by [panchayatId]. Never stores passwords or secrets.
class DriverModel {
  const DriverModel({
    required this.id,
    required this.panchayatId,
    required this.name,
    required this.mobileNumber,
    required this.email,
    required this.licenceNumber,
    required this.licenceExpiry,
    this.assignedVehicleId,
    this.assignedVehicleNumber,
    required this.employmentStatus,
  });

  final String id;
  final String panchayatId;
  final String name;
  final String mobileNumber;
  final String email;
  final String licenceNumber;
  final DateTime licenceExpiry;
  final String? assignedVehicleId;
  final String? assignedVehicleNumber;
  final DriverEmploymentStatus employmentStatus;

  bool get isActiveForAssignment =>
      employmentStatus == DriverEmploymentStatus.active;

  DriverModel copyWith({
    String? id,
    String? panchayatId,
    String? name,
    String? mobileNumber,
    String? email,
    String? licenceNumber,
    DateTime? licenceExpiry,
    String? assignedVehicleId,
    String? assignedVehicleNumber,
    bool clearAssignedVehicle = false,
    DriverEmploymentStatus? employmentStatus,
  }) {
    return DriverModel(
      id: id ?? this.id,
      panchayatId: panchayatId ?? this.panchayatId,
      name: name ?? this.name,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      licenceNumber: licenceNumber ?? this.licenceNumber,
      licenceExpiry: licenceExpiry ?? this.licenceExpiry,
      assignedVehicleId: clearAssignedVehicle
          ? null
          : (assignedVehicleId ?? this.assignedVehicleId),
      assignedVehicleNumber: clearAssignedVehicle
          ? null
          : (assignedVehicleNumber ?? this.assignedVehicleNumber),
      employmentStatus: employmentStatus ?? this.employmentStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'panchayat_id': panchayatId,
        'name': name,
        'mobile_number': mobileNumber,
        'email': email,
        'licence_number': licenceNumber,
        'licence_expiry': licenceExpiry.toIso8601String(),
        'assigned_vehicle_id': assignedVehicleId,
        'assigned_vehicle_number': assignedVehicleNumber,
        'employment_status': employmentStatus.name,
      };
}
