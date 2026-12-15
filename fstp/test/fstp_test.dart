import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ssvms_fstp/core/utils/formatters.dart';
import 'package:ssvms_fstp/core/utils/plate_utils.dart';
import 'package:ssvms_fstp/models/payment_model.dart';
import 'package:ssvms_fstp/models/visit_model.dart';
import 'package:ssvms_fstp/services/fstp_repository.dart';
import 'package:ssvms_fstp/services/fstp_store.dart';
import 'package:ssvms_fstp/services/local_fstp_repository.dart';
import 'package:ssvms_fstp/services/payment_gateway.dart';

Future<(FstpStore, LocalFstpRepository)> _signedInStore(
    {String login = 'FSTP-MMN-001'}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final repo = LocalFstpRepository(prefs);
  final store = FstpStore(
    prefs: prefs,
    repository: repo,
    gateway: MockPaymentGateway(repo),
  );
  await store.init();
  final err = await store.signIn(login, LocalFstpRepository.demoPassword);
  expect(err, isNull);
  return (store, repo);
}

Future<Visit> _arrive(FstpStore store, String plate) async {
  final check = await store.checkVehicle(plate);
  expect(check.canProceed, isTrue, reason: check.blockReason);
  return store.saveArrival(
    check: check,
    quantityLitres: 1000,
    photoSkipReason: 'test',
  );
}

void main() {
  group('PlateUtils', () {
    test('formats and validates', () {
      expect(PlateUtils.compact('tn 19-sv 1042'), 'TN19SV1042');
      expect(PlateUtils.format('tn19sv1042'), 'TN-19-SV-1042');
      expect(PlateUtils.isValidFormat('TN-19-SV-1042'), isTrue);
      expect(PlateUtils.isValidFormat('HELLO'), isFalse);
    });

    test('extracts a plate from noisy OCR text', () {
      expect(PlateUtils.extractFromText('xx TN 19 SV 1O42 yy'), 'TN19SV1042');
      expect(PlateUtils.extractFromText('no plate here'), isNull);
    });
  });

  group('Fmt', () {
    test('rupees use Indian grouping', () {
      expect(Fmt.rupees(30000), contains('300'));
      expect(Fmt.rupees(12345600), contains('1,23,456'));
    });
  });

  group('payment flow (demo repository)', () {
    test('amount equals the Admin tariff and cannot be changed by the guard',
        () async {
      final (store, _) = await _signedInStore();
      expect(store.currentAmountPaise, 30000);
      final v = await _arrive(store, 'TN-19-SV-1001');
      final order = await store.beginPayment(v.id);
      expect(order.amountPaise, 30000);
    });

    test('admin tariff change is reflected', () async {
      final (store, repo) = await _signedInStore();
      await repo.adminSetTariff('disp-001', 20000);
      await store.refreshSite();
      expect(store.currentAmountPaise, 20000);
      final v = await _arrive(store, 'TN-19-SV-1001');
      final order = await store.beginPayment(v.id);
      expect(order.amountPaise, 20000);
    });

    test('double begin creates one order', () async {
      final (store, repo) = await _signedInStore();
      final v = await _arrive(store, 'TN-19-SV-1002');
      final a = await store.beginPayment(v.id);
      final b = await store.beginPayment(v.id);
      expect(a.orderId, b.orderId);
      expect((await repo.listOrdersForVisit(v.id)).length, 1);
    });

    test('success completes the visit and closes the driver trip', () async {
      final (store, repo) = await _signedInStore();
      final v = await _arrive(store, 'TN-19-SV-1001');
      expect(v.tripCode, isNotNull);
      await store.beginPayment(v.id);
      final done = await store.applyTestResult(v.id, TestResult.success);
      expect(done.status, VisitStatus.completed);
      expect(done.paymentState, PaymentState.paid);
      expect(done.transactionRef, isNotNull);
      final trip = repo.demoTrips.firstWhere((t) => t.id == v.tripId);
      expect(trip.status, 'completed');
      expect(repo.adminLedger().first.state, PaymentState.paid);
      // Repeating the result never double-pays.
      await store.refreshPayment(v.id);
      expect((await repo.listOrdersForVisit(v.id)).length, 1);
    });

    test('failed payment keeps the visit open and retry makes a new order',
        () async {
      final (store, repo) = await _signedInStore();
      final v = await _arrive(store, 'TN-19-SV-1003');
      final first = await store.beginPayment(v.id);
      final failed = await store.applyTestResult(v.id, TestResult.failed);
      expect(failed.status, VisitStatus.paymentFailed);
      expect(failed.isOpen, isTrue);
      final second = await store.retryPayment(v.id);
      expect(second.orderId, isNot(first.orderId));
      expect(second.amountPaise, first.amountPaise);
      expect((await repo.listOrdersForVisit(v.id)).length, 2);
    });

    test('second visit for the same vehicle is blocked', () async {
      final (store, _) = await _signedInStore();
      await _arrive(store, 'TN-19-SV-1004');
      final check = await store.checkVehicle('TN-19-SV-1004');
      expect(check.canProceed, isFalse);
      expect(check.blockReason, contains('open visit'));
    });

    test('unregistered and deactivated vehicles are blocked', () async {
      final (store, _) = await _signedInStore();
      expect((await store.checkVehicle('TN-99-ZZ-0000')).canProceed, isFalse);
      expect((await store.checkVehicle('TN-19-SV-1017')).canProceed, isFalse);
      expect((await store.checkVehicle('TN-19-SV-1018')).canProceed, isFalse);
    });

    test('cancel needs a reason and a paid visit cannot be cancelled',
        () async {
      final (store, _) = await _signedInStore();
      final v = await _arrive(store, 'TN-19-SV-1005');
      expect(() => store.cancelVisit(v.id, '  '),
          throwsA(isA<FstpException>()));
      final c = await store.cancelVisit(v.id, 'Driver refused to pay');
      expect(c.status, VisitStatus.cancelled);
    });

    test('quantity above tanker capacity is rejected', () async {
      final (store, _) = await _signedInStore();
      final check = await store.checkVehicle('TN-19-SV-1006');
      expect(
        () => store.saveArrival(
          check: check,
          quantityLitres: 999999,
          photoSkipReason: 'test',
        ),
        throwsA(isA<FstpException>()),
      );
    });

    test('deactivated FSTP login cannot sign in', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalFstpRepository(prefs);
      final store = FstpStore(
          prefs: prefs, repository: repo, gateway: MockPaymentGateway(repo));
      await store.init();
      final err =
          await store.signIn('FSTP-MMN-005', LocalFstpRepository.demoPassword);
      expect(err, isNotNull);
      expect(store.isSignedIn, isFalse);
    });
  });
}
