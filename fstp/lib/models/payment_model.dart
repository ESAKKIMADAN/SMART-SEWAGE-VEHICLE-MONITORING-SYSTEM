/// Payment state of a visit / order.
///
/// `adminName` matches the values the Admin portal already uses in the shared
/// `payments` table: pending | paid | failed.
enum PaymentState {
  notStarted('not_started', 'Not started'),
  pending('pending', 'Pending'),
  paid('paid', 'Paid'),
  failed('failed', 'Failed');

  const PaymentState(this.api, this.label);
  final String api;
  final String label;

  static PaymentState parse(String? s) => PaymentState.values.firstWhere(
        (v) => v.api == s,
        orElse: () => PaymentState.notStarted,
      );
}

/// Result returned by [PaymentGateway.checkStatus].
class PaymentStatus {
  const PaymentStatus({
    required this.state,
    this.transactionRef,
    this.paidAt,
    this.message,
  });

  final PaymentState state;
  final String? transactionRef;
  final DateTime? paidAt;
  final String? message;
}

/// A payment order for one visit attempt.
///
/// One visit can have several orders (one per retry after a failure) but only
/// ONE order can be pending at a time (no duplicate orders on double-tap).
class PaymentOrder {
  const PaymentOrder({
    required this.orderId,
    required this.visitId,
    required this.panchayatId,
    required this.fstpId,
    required this.amountPaise,
    required this.qrPayload,
    required this.createdAt,
    this.currency = 'INR',
    this.state = PaymentState.pending,
    this.isTest = true,
    this.attempt = 1,
    this.transactionRef,
    this.paidAt,
  });

  final String orderId;
  final String visitId;
  final String panchayatId;
  final String fstpId;
  final int amountPaise;
  final String currency;
  final PaymentState state;
  final String qrPayload;
  final bool isTest;
  final int attempt;
  final String? transactionRef;
  final DateTime? paidAt;
  final DateTime createdAt;

  PaymentOrder copyWith({
    PaymentState? state,
    String? transactionRef,
    DateTime? paidAt,
  }) {
    return PaymentOrder(
      orderId: orderId,
      visitId: visitId,
      panchayatId: panchayatId,
      fstpId: fstpId,
      amountPaise: amountPaise,
      qrPayload: qrPayload,
      createdAt: createdAt,
      currency: currency,
      state: state ?? this.state,
      isTest: isTest,
      attempt: attempt,
      transactionRef: transactionRef ?? this.transactionRef,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'order_id': orderId,
        'visit_id': visitId,
        'panchayat_id': panchayatId,
        'fstp_id': fstpId,
        'amount_paise': amountPaise,
        'currency': currency,
        'status': state.api,
        'qr_payload': qrPayload,
        'is_test': isTest,
        'attempt': attempt,
        'transaction_ref': transactionRef,
        'paid_at': paidAt?.toUtc().toIso8601String(),
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory PaymentOrder.fromJson(Map<String, dynamic> j) => PaymentOrder(
        orderId: j['order_id'].toString(),
        visitId: j['visit_id'].toString(),
        panchayatId: (j['panchayat_id'] ?? '').toString(),
        fstpId: (j['fstp_id'] ?? '').toString(),
        amountPaise: (j['amount_paise'] as num).toInt(),
        currency: (j['currency'] ?? 'INR').toString(),
        state: PaymentState.parse(j['status']?.toString()),
        qrPayload: (j['qr_payload'] ?? '').toString(),
        isTest: (j['is_test'] as bool?) ?? true,
        attempt: (j['attempt'] as num?)?.toInt() ?? 1,
        transactionRef: j['transaction_ref']?.toString(),
        paidAt: j['paid_at'] == null
            ? null
            : DateTime.parse(j['paid_at'].toString()).toUtc(),
        createdAt: DateTime.parse(j['created_at'].toString()).toUtc(),
      );
}

/// One row the Admin portal sees in its payment details screen
/// (trip ID, vehicle number, FSTP, amount, method, status, reference, time).
class LedgerRow {
  const LedgerRow({
    required this.visitId,
    required this.tripCode,
    required this.vehicleNumber,
    required this.fstpName,
    required this.amountPaise,
    required this.method,
    required this.state,
    required this.reference,
    required this.time,
    required this.isTest,
  });

  final String visitId;
  final String tripCode;
  final String vehicleNumber;
  final String fstpName;
  final int amountPaise;
  final String method;
  final PaymentState state;
  final String reference;
  final DateTime time;
  final bool isTest;
}
