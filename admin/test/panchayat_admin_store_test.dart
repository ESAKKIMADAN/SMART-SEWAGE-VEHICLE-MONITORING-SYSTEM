import 'package:admin/services/panchayat_admin_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PanchayatAdminStore admin data', () {
    late PanchayatAdminStore store;

    setUp(() {
      store = PanchayatAdminStore();
    });

    tearDown(() {
      store.dispose();
    });

    test('vehicle login ID uniqueness ignores case and supports edits', () {
      final vehicle = store.vehicles.first;

      expect(store.vehicleNumberExists(vehicle.registrationNumber), isTrue);
      expect(
        store.vehicleNumberExists(
          vehicle.registrationNumber.toLowerCase(),
          exceptId: vehicle.id,
        ),
        isFalse,
      );
    });

    test('login controls update state without creating password data', () {
      final vehicle = store.vehicles.first;

      store.requestVehiclePasswordReset(vehicle.id);
      store.setVehicleLoginEnabled(vehicle.id, false);

      final updated = store.vehicles.firstWhere(
        (item) => item.id == vehicle.id,
      );
      expect(updated.passwordResetRequired, isTrue);
      expect(updated.loginEnabled, isFalse);
      expect(updated.toJson().containsKey('password'), isFalse);
    });

    test('daily payment KPIs match records dated today', () {
      final today = DateTime.now();
      final paymentsToday = store.payments.where(
        (payment) =>
            payment.createdAt.year == today.year &&
            payment.createdAt.month == today.month &&
            payment.createdAt.day == today.day,
      );
      final paidToday = paymentsToday
          .where((payment) => payment.isVerifiedPaid)
          .fold<double>(0, (total, payment) => total + payment.amount);

      expect(
        store.paymentsTodayCount,
        paymentsToday.where((payment) => payment.isVerifiedPaid).length,
      );
      expect(store.paymentsTodayTotal, paidToday);
      expect(store.paymentsTodayTotal, 0);
    });

    test(
      'owner deactivation preserves associated vehicles and trip records',
      () {
        final owner = store.owners.first;
        final vehicles = store.vehiclesForOwner(owner.id);
        final vehicleIds = vehicles.map((vehicle) => vehicle.id).toSet();
        final tripIds = store.trips
            .where((trip) => vehicleIds.contains(trip.vehicleId))
            .map((trip) => trip.id)
            .toSet();

        store.setOwnerActive(owner.id, false);

        expect(
          store.owners.firstWhere((item) => item.id == owner.id).isActive,
          isFalse,
        );
        expect(
          store.vehiclesForOwner(owner.id).map((vehicle) => vehicle.id).toSet(),
          vehicleIds,
        );
        expect(
          store.trips
              .where((trip) => vehicleIds.contains(trip.vehicleId))
              .map((trip) => trip.id)
              .toSet(),
          tripIds,
        );
      },
    );

    test('owner registration number uniqueness is case insensitive', () {
      final owner = store.owners.first;

      expect(store.ownerRegistrationExists(owner.registrationDetails), isTrue);
      expect(
        store.ownerRegistrationExists(
          owner.registrationDetails.toLowerCase(),
          exceptId: owner.id,
        ),
        isFalse,
      );
    });
  });
}
