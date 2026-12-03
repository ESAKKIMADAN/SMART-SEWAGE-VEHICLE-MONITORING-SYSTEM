/// Vehicle owner entity scoped by [panchayatId].
class OwnerModel {
  const OwnerModel({
    required this.id,
    required this.panchayatId,
    required this.name,
    required this.mobileNumber,
    required this.email,
    required this.address,
    required this.registrationDetails,
    required this.isActive,
  });

  final String id;
  final String panchayatId;
  final String name;
  final String mobileNumber;
  final String email;
  final String address;
  final String registrationDetails;
  final bool isActive;

  OwnerModel copyWith({
    String? id,
    String? panchayatId,
    String? name,
    String? mobileNumber,
    String? email,
    String? address,
    String? registrationDetails,
    bool? isActive,
  }) {
    return OwnerModel(
      id: id ?? this.id,
      panchayatId: panchayatId ?? this.panchayatId,
      name: name ?? this.name,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      address: address ?? this.address,
      registrationDetails: registrationDetails ?? this.registrationDetails,
      isActive: isActive ?? this.isActive,
    );
  }

  factory OwnerModel.fromJson(Map<String, dynamic> json) {
    return OwnerModel(
      id: json['id'] as String,
      panchayatId: json['panchayat_id'] as String,
      name: json['name'] as String,
      mobileNumber: json['mobile_number'] as String? ?? '',
      email: json['email'] as String? ?? '',
      address: json['address'] as String? ?? '',
      registrationDetails: json['registration_details'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'panchayat_id': panchayatId,
        'name': name,
        'mobile_number': mobileNumber,
        'email': email,
        'address': address,
        'registration_details': registrationDetails,
        'is_active': isActive,
      };
}
