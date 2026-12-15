import 'payment_model.dart';

/// Visit status: ARRIVED > PAYMENT_PENDING > PAID > COMPLETED.
/// Also PAYMENT_FAILED and CANCELLED (reason required).
enum VisitStatus {
  arrived('ARRIVED', 'Arrived'),
  paymentPending('PAYMENT_PENDING', 'Payment pending'),
  paymentFailed('PAYMENT_FAILED', 'Payment failed'),
  paid('PAID', 'Paid'),
  completed('COMPLETED', 'Completed'),
  cancelled('CANCELLED', 'Cancelled');

  const VisitStatus(this.api, this.label);
  final String api;
  final String label;

  /// An open visit blocks a second visit for the same vehicle.
  bool get isOpen =>
      this == VisitStatus.arrived ||
      this == VisitStatus.paymentPending ||
      this == VisitStatus.paymentFailed ||
      this == VisitStatus.paid;

  static VisitStatus parse(String? s) => VisitStatus.values.firstWhere(
        (v) => v.api == s,
        orElse: () => VisitStatus.arrived,
      );
}

DateTime? _dt(dynamic v) =>
    v == null ? null : DateTime.parse(v.toString()).toUtc();

/// One vehicle visit at the FSTP gate.
///
/// Holds everything the PDF asks to save for each visit: Visit ID, vehicle
/// number, driver name and phone, FSTP ID, security user ID, reach time,
/// vehicle photo, quantity, remarks, amount, payment order ID, payment status,
/// transaction reference, payment time and finish time.
class Visit {
  const Visit({
    required this.id,
    required this.panchayatId,
    required this.fstpId,
    required this.fstpName,
    required this.vehicleNumber,
    required this.driverName,
    required this.driverPhone,
    required this.ownerName,
    required this.securityUserId,
    required this.securityLoginId,
    required this.reachTime,
    this.vehicleId,
    this.photoPath,
    this.quantityLitres,
    this.remarks = '',
    this.amountPaise,
    this.paymentOrderId,
    this.paymentState = PaymentState.notStarted,
    this.transactionRef,
    this.paymentTime,
    this.finishTime,
    this.status = VisitStatus.arrived,
    this.cancelReason,
    this.tripId,
    this.tripCode,
    this.plateScanned,
    this.plateCorrected = false,
    this.createdOffline = false,
  });

  final String id;
  final String panchayatId;
  final String fstpId;
  final String fstpName;
  final String vehicleNumber;
  final String? vehicleId;
  final String driverName;
  final String driverPhone;
  final String ownerName;
  final String securityUserId;
  final String securityLoginId;
  final DateTime reachTime;

  /// Storage path (Supabase) or local reference (demo) of the vehicle photo.
  final String? photoPath;
  final int? quantityLitres;
  final String remarks;

  /// Amount actually charged for this visit (copied from the Admin tariff
  /// when the payment order is created).
  final int? amountPaise;
  final String? paymentOrderId;
  final PaymentState paymentState;
  final String? transactionRef;
  final DateTime? paymentTime;
  final DateTime? finishTime;
  final VisitStatus status;
  final String? cancelReason;

  /// Driver-app trip this visit belongs to (closed when payment succeeds).
  final String? tripId;
  final String? tripCode;

  /// What the camera read, and whether the guard had to correct it.
  final String? plateScanned;
  final bool plateCorrected;

  /// True when the arrival was saved offline and synced later.
  final bool createdOffline;

  bool get isOpen => status.isOpen;
  bool get hasPhoto => photoPath != null && photoPath!.isNotEmpty;

  Visit copyWith({
    String? photoPath,
    int? quantityLitres,
    String? remarks,
    int? amountPaise,
    String? paymentOrderId,
    PaymentState? paymentState,
    String? transactionRef,
    DateTime? paymentTime,
    DateTime? finishTime,
    VisitStatus? status,
    String? cancelReason,
    String? tripId,
    String? tripCode,
    bool? createdOffline,
  }) {
    return Visit(
      id: id,
      panchayatId: panchayatId,
      fstpId: fstpId,
      fstpName: fstpName,
      vehicleNumber: vehicleNumber,
      vehicleId: vehicleId,
      driverName: driverName,
      driverPhone: driverPhone,
      ownerName: ownerName,
      securityUserId: securityUserId,
      securityLoginId: securityLoginId,
      reachTime: reachTime,
      photoPath: photoPath ?? this.photoPath,
      quantityLitres: quantityLitres ?? this.quantityLitres,
      remarks: remarks ?? this.remarks,
      amountPaise: amountPaise ?? this.amountPaise,
      paymentOrderId: paymentOrderId ?? this.paymentOrderId,
      paymentState: paymentState ?? this.paymentState,
      transactionRef: transactionRef ?? this.transactionRef,
      paymentTime: paymentTime ?? this.paymentTime,
      finishTime: finishTime ?? this.finishTime,
      status: status ?? this.status,
      cancelReason: cancelReason ?? this.cancelReason,
      tripId: tripId ?? this.tripId,
      tripCode: tripCode ?? this.tripCode,
      plateScanned: plateScanned,
      plateCorrected: plateCorrected,
      createdOffline: createdOffline ?? this.createdOffline,
    );
  }

  /// Column names = table `fstp_visits` (see `supabase/fstp_setup.sql`).
  Map<String, dynamic> toJson() => {
        'id': id,
        'panchayat_id': panchayatId,
        'fstp_id': fstpId,
        'fstp_name': fstpName,
        'vehicle_number': vehicleNumber,
        'vehicle_id': vehicleId,
        'driver_name': driverName,
        'driver_phone': driverPhone,
        'owner_name': ownerName,
        'security_user_id': securityUserId,
        'security_login_id': securityLoginId,
        'reach_time': reachTime.toUtc().toIso8601String(),
        'photo_path': photoPath,
        'quantity_litres': quantityLitres,
        'remarks': remarks,
        'amount_paise': amountPaise,
        'payment_order_id': paymentOrderId,
        'payment_status': paymentState.api,
        'transaction_ref': transactionRef,
        'payment_time': paymentTime?.toUtc().toIso8601String(),
        'finish_time': finishTime?.toUtc().toIso8601String(),
        'status': status.api,
        'cancel_reason': cancelReason,
        'trip_id': tripId,
        'trip_code': tripCode,
        'plate_scanned': plateScanned,
        'plate_corrected': plateCorrected,
        'created_offline': createdOffline,
      };

  factory Visit.fromJson(Map<String, dynamic> j) => Visit(
        id: j['id'].toString(),
        panchayatId: (j['panchayat_id'] ?? '').toString(),
        fstpId: (j['fstp_id'] ?? '').toString(),
        fstpName: (j['fstp_name'] ?? '').toString(),
        vehicleNumber: (j['vehicle_number'] ?? '').toString(),
        vehicleId: j['vehicle_id']?.toString(),
        driverName: (j['driver_name'] ?? '').toString(),
        driverPhone: (j['driver_phone'] ?? '').toString(),
        ownerName: (j['owner_name'] ?? '').toString(),
        securityUserId: (j['security_user_id'] ?? '').toString(),
        securityLoginId: (j['security_login_id'] ?? '').toString(),
        reachTime: _dt(j['reach_time']) ?? DateTime.now().toUtc(),
        photoPath: j['photo_path']?.toString(),
        quantityLitres: (j['quantity_litres'] as num?)?.toInt(),
        remarks: (j['remarks'] ?? '').toString(),
        amountPaise: (j['amount_paise'] as num?)?.toInt(),
        paymentOrderId: j['payment_order_id']?.toString(),
        paymentState: PaymentState.parse(j['payment_status']?.toString()),
        transactionRef: j['transaction_ref']?.toString(),
        paymentTime: _dt(j['payment_time']),
        finishTime: _dt(j['finish_time']),
        status: VisitStatus.parse(j['status']?.toString()),
        cancelReason: j['cancel_reason']?.toString(),
        tripId: j['trip_id']?.toString(),
        tripCode: j['trip_code']?.toString(),
        plateScanned: j['plate_scanned']?.toString(),
        plateCorrected: (j['plate_corrected'] as bool?) ?? false,
        createdOffline: (j['created_offline'] as bool?) ?? false,
      );
}

/// One immutable audit-log entry. Logs can be added but never edited or
/// deleted (the repository has no update/delete method, and the database
/// blocks UPDATE/DELETE with a trigger).
class VisitLog {
  const VisitLog({
    required this.id,
    required this.fstpId,
    required this.panchayatId,
    required this.userId,
    required this.action,
    required this.createdAt,
    this.visitId,
    this.details = '',
  });

  final String id;
  final String? visitId;
  final String fstpId;
  final String panchayatId;
  final String userId;
  final String action;
  final String details;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'visit_id': visitId,
        'fstp_id': fstpId,
        'panchayat_id': panchayatId,
        'user_id': userId,
        'action': action,
        'details': details,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory VisitLog.fromJson(Map<String, dynamic> j) => VisitLog(
        id: j['id'].toString(),
        visitId: j['visit_id']?.toString(),
        fstpId: (j['fstp_id'] ?? '').toString(),
        panchayatId: (j['panchayat_id'] ?? '').toString(),
        userId: (j['user_id'] ?? '').toString(),
        action: (j['action'] ?? '').toString(),
        details: (j['details'] ?? '').toString(),
        createdAt: _dt(j['created_at']) ?? DateTime.now().toUtc(),
      );
}
