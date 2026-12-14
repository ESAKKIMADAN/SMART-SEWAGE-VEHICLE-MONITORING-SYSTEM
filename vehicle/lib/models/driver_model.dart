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

/// Driver profile entity scoped by [panchayatId].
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

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: json['id'] as String,
      panchayatId: json['panchayat_id'] as String,
      name: json['name'] as String,
      mobileNumber: json['mobile_number'] as String,
      email: json['email'] as String,
      licenceNumber: json['licence_number'] as String,
      licenceExpiry: DateTime.parse(json['licence_expiry'] as String),
      assignedVehicleId: json['assigned_vehicle_id'] as String?,
      assignedVehicleNumber: json['assigned_vehicle_number'] as String?,
      employmentStatus: DriverEmploymentStatus.fromName(
        json['employment_status'] as String?,
      ),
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
