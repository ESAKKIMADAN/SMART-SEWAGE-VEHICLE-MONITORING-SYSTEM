import '../core/utils/formatters.dart';
import '../models/payment_model.dart';
import 'fstp_repository.dart';

/// ALL payment code sits behind this one interface, so when the original
/// gateway is added only ONE class changes (swap [MockPaymentGateway] for
/// [RealPaymentGateway] in `main.dart`).
abstract class PaymentGateway {
  Future<PaymentOrder> createOrder(String visitId, int amountPaise);
  Future<PaymentStatus> checkStatus(String orderId);
}

/// Result a tester can force on a pending test order.
enum TestResult { success, failed, pending }

/// TEST gateway used now. No real money moves.
///
/// * The QR holds test data only and uses the `ssvms-test://` scheme, so no
///   real UPI app can ever try to pay it.
/// * The test result is chosen on the security phone with the
///   Success / Failed / Pending buttons ([setTestResult]). Those buttons are
///   not shown in a live build (`FSTP_TEST_MODE=false`).
class MockPaymentGateway implements PaymentGateway {
  MockPaymentGateway(this._repo);

  final FstpRepository _repo;

  /// Payload encoded in the QR. The Driver app reads `amt` (paise) and shows
  /// it as a fixed, non-editable amount.
  static String buildQrPayload({
    required String orderId,
    required String visitId,
    required String fstpId,
    required int amountPaise,
  }) {
    return Uri(
      scheme: 'ssvms-test',
      host: 'pay',
      queryParameters: {
        'order': orderId,
        'visit': visitId,
        'fstp': fstpId,
        'amt': amountPaise.toString(),
        'cur': 'INR',
        'test': '1',
      },
    ).toString();
  }

  @override
  Future<PaymentOrder> createOrder(String visitId, int amountPaise) async {
    final visit = await _repo.getVisit(visitId);
    if (visit == null) {
      throw const FstpException('Visit not found. Cannot create a payment.');
    }
    if (amountPaise <= 0) {
      throw const FstpException('Invalid amount.');
    }

    final orders = await _repo.listOrdersForVisit(visitId);

    // Never two orders for one visit at the same time: reuse the pending one.
    for (final o in orders) {
      if (o.state == PaymentState.pending) return o;
    }
    if (orders.any((o) => o.state == PaymentState.paid)) {
      throw const FstpException('This visit is already paid.');
    }

    final attempt = orders.length + 1;
    final id = Fmt.orderId(visitId, attempt);
    final order = PaymentOrder(
      orderId: id,
      visitId: visitId,
      panchayatId: visit.panchayatId,
      fstpId: visit.fstpId,
      amountPaise: amountPaise,
      qrPayload: buildQrPayload(
        orderId: id,
        visitId: visitId,
        fstpId: visit.fstpId,
        amountPaise: amountPaise,
      ),
      createdAt: DateTime.now().toUtc(),
      isTest: true,
      attempt: attempt,
    );
    return _repo.saveOrder(order);
  }

  @override
  Future<PaymentStatus> checkStatus(String orderId) async {
    final o = await _repo.getOrder(orderId);
    if (o == null) {
      throw const FstpException('Payment order not found.');
    }
    return PaymentStatus(
      state: o.state,
      transactionRef: o.transactionRef,
      paidAt: o.paidAt,
    );
  }

  /// TEST ONLY - not part of [PaymentGateway].
  Future<void> setTestResult(String orderId, TestResult result) async {
    final o = await _repo.getOrder(orderId);
    if (o == null) {
      throw const FstpException('Payment order not found.');
    }
    if (o.state != PaymentState.pending) {
      throw FstpException(
        'This order is already ${o.state.label.toLowerCase()}. '
        '${o.state == PaymentState.failed ? 'Generate a new QR to retry.' : ''}',
      );
    }
    switch (result) {
      case TestResult.success:
        await _repo.saveOrder(o.copyWith(
          state: PaymentState.paid,
          transactionRef: Fmt.testTxnRef(),
          paidAt: DateTime.now().toUtc(),
        ));
      case TestResult.failed:
        await _repo.saveOrder(o.copyWith(state: PaymentState.failed));
      case TestResult.pending:
        await _repo.saveOrder(o.copyWith(state: PaymentState.pending));
    }
  }
}

/// ORIGINAL gateway - added later, this is the only class that changes.
///
/// When the real provider is approved:
///  * the BACKEND creates the order with the provider and returns the QR /
///    intent (the app never holds gateway secret keys),
///  * the BACKEND verifies payment with the provider API or a signed webhook,
///  * the app only shows the result. Screenshots or SMS are never proof.
class RealPaymentGateway implements PaymentGateway {
  const RealPaymentGateway();

  @override
  Future<PaymentOrder> createOrder(String visitId, int amountPaise) async {
    throw UnimplementedError(
      'Original payment gateway is not connected yet. '
      'Call the backend "create payment order" API here.',
    );
  }

  @override
  Future<PaymentStatus> checkStatus(String orderId) async {
    throw UnimplementedError(
      'Original payment gateway is not connected yet. '
      'Call the backend "payment status" API here.',
    );
  }
}
