enum PaymentMethod {
  upi('UPI'),
  cash('Cash');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromName(String? value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentMethod.upi,
    );
  }
}

enum PaymentStatus {
  paid('Paid'),
  pending('Pending'),
  failed('Failed');

  const PaymentStatus(this.label);
  final String label;

  static PaymentStatus fromName(String? value) {
    return PaymentStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentStatus.pending,
    );
  }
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

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'] as String,
      panchayatId: json['panchayat_id'] as String,
      tripId: json['trip_id'] as String? ?? '',
      tripCode: json['trip_code'] as String? ?? '',
      vehicleNumber: json['vehicle_number'] as String? ?? '',
      disposalLocationId: json['disposal_location_id'] as String? ?? '',
      disposalLocationName: json['disposal_location_name'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      method: PaymentMethod.fromName(json['method'] as String?),
      status: PaymentStatus.fromName(json['status'] as String?),
      referenceNumber: json['reference_number'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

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
      };
}
