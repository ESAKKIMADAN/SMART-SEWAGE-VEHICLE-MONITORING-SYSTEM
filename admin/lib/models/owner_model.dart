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
    this.contactPerson = '',
    this.panchayatName = '',
  });

  final String id;
  final String panchayatId;
  final String name;
  final String mobileNumber;
  final String email;
  final String address;
  final String registrationDetails;
  final bool isActive;
  final String contactPerson;
  final String panchayatName;

  OwnerModel copyWith({
    String? id,
    String? panchayatId,
    String? name,
    String? mobileNumber,
    String? email,
    String? address,
    String? registrationDetails,
    bool? isActive,
    String? contactPerson,
    String? panchayatName,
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
      contactPerson: contactPerson ?? this.contactPerson,
      panchayatName: panchayatName ?? this.panchayatName,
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
    'contact_person': contactPerson,
    'panchayat_name': panchayatName,
  };
}
