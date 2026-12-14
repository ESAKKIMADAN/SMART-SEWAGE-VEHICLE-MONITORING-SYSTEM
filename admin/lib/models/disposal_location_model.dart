/// Government-authorised sewage disposal point scoped by [panchayatId].
class DisposalLocationModel {
  const DisposalLocationModel({
    required this.id,
    required this.panchayatId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.geofenceRadiusMeters,
    required this.contactPerson,
    required this.contactNumber,
    required this.isOperational,
    required this.instructions,
    this.loginId = '',
    this.loginEnabled = true,
    this.passwordResetRequired = false,
  });

  final String id;
  final String panchayatId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double geofenceRadiusMeters;
  final String contactPerson;
  final String contactNumber;
  final bool isOperational;
  final String instructions;
  final String loginId;
  final bool loginEnabled;
  final bool passwordResetRequired;

  DisposalLocationModel copyWith({
    String? id,
    String? panchayatId,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    double? geofenceRadiusMeters,
    String? contactPerson,
    String? contactNumber,
    bool? isOperational,
    String? instructions,
    String? loginId,
    bool? loginEnabled,
    bool? passwordResetRequired,
  }) {
    return DisposalLocationModel(
      id: id ?? this.id,
      panchayatId: panchayatId ?? this.panchayatId,
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geofenceRadiusMeters:
          geofenceRadiusMeters ?? this.geofenceRadiusMeters,
      contactPerson: contactPerson ?? this.contactPerson,
      contactNumber: contactNumber ?? this.contactNumber,
      isOperational: isOperational ?? this.isOperational,
      instructions: instructions ?? this.instructions,
      loginId: loginId ?? this.loginId,
      loginEnabled: loginEnabled ?? this.loginEnabled,
      passwordResetRequired:
          passwordResetRequired ?? this.passwordResetRequired,
    );
  }

  factory DisposalLocationModel.fromJson(Map<String, dynamic> json) {
    return DisposalLocationModel(
      id: json['id'] as String,
      panchayatId: json['panchayat_id'] as String,
      name: json['name'] as String,
      address: json['address'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      geofenceRadiusMeters:
          (json['geofence_radius_meters'] as num?)?.toDouble() ?? 150,
      contactPerson: json['contact_person'] as String? ?? '',
      contactNumber: json['contact_number'] as String? ?? '',
      isOperational: json['is_operational'] as bool? ?? true,
      instructions: json['instructions'] as String? ?? '',
      loginId: json['login_id'] as String? ?? '',
      loginEnabled: json['login_enabled'] as bool? ?? true,
      passwordResetRequired: json['password_reset_required'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'panchayat_id': panchayatId,
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'geofence_radius_meters': geofenceRadiusMeters,
        'contact_person': contactPerson,
        'contact_number': contactNumber,
        'is_operational': isOperational,
        'instructions': instructions,
        'login_id': loginId,
        'login_enabled': loginEnabled,
        'password_reset_required': passwordResetRequired,
      };
}
