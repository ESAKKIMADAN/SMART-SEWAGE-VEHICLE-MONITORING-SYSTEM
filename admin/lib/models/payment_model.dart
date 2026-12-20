enum PaymentMethod {
  upi('UPI'),
  cash('Cash');

  const PaymentMethod(this.label);
  final String label;
}

enum PaymentStatus {
  paid('Paid'),
  pending('Pending'),
  failed('Failed');

  const PaymentStatus(this.label);
  final String label;
}

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.panchayatId,
    required this.tripId,
    required this.tripCode,
    required this.vehicleNumber,
    required this.disposalLocationId,
    required this.disposalLocationName,
    required this.amount,
    required this.method,
    required this.status,
    required this.referenceNumber,
    required this.createdAt,
    this.isProviderVerified = false,
  });

  final String id;
  final String panchayatId;
  final String tripId;
  final String tripCode;
  final String vehicleNumber;
  final String disposalLocationId;
  final String disposalLocationName;
  final double amount;
  final PaymentMethod method;
  final PaymentStatus status;
  final String referenceNumber;
  final DateTime createdAt;
  final bool isProviderVerified;

  bool get isVerifiedPaid => status == PaymentStatus.paid && isProviderVerified;

  Map<String, dynamic> toJson() => {
    'id': id,
    'panchayat_id': panchayatId,
    'trip_id': tripId,
    'trip_code': tripCode,
    'vehicle_number': vehicleNumber,
    'disposal_location_id': disposalLocationId,
    'disposal_location_name': disposalLocationName,
    'amount': amount,
    'method': method.name,
    'status': status.name,
    'reference_number': referenceNumber,
    'created_at': createdAt.toIso8601String(),
    'is_provider_verified': isProviderVerified,
  };
}
