import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panchayat_admin/app.dart';
import 'package:panchayat_admin/models/trip_model.dart';
import 'package:panchayat_admin/models/vehicle_model.dart';
import 'package:panchayat_admin/services/panchayat_admin_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('VehicleModel & TripModel serialize identically to Driver/Supabase schema', () {
    final now = DateTime(2026, 12, 3, 10, 0);
    final vehicle = VehicleModel(
      id: 'veh-01',
      panchayatId: 'chengalpattu-panchayat-01',
      registrationNumber: 'TN-19-SV-1042',
      vehicleType: 'Vacuum Suction Tanker',
      capacityLitres: 6000,
      ownerId: 'own-01',
      ownerName: 'K. Murugan',
      ownerPhone: '+91 98400 77889',
      ownerEmail: 'chengalpattu.fleet@gmail.com',
      assignedDriverId: 'drv-01',
      assignedDriverName: 'Madan Kumar',
      insuranceExpiry: now,
      fitnessExpiry: now,
      status: VehicleStatus.assigned,
      lastKnownLat: 12.6995,
      lastKnownLng: 79.9685,
    );
    final vRound = VehicleModel.fromJson(vehicle.toJson());
    expect(vRound.ownerPhone, '+91 98400 77889');
    expect(vRound.ownerEmail, 'chengalpattu.fleet@gmail.com');
    expect(vRound.registrationNumber, 'TN-19-SV-1042');

    final trip = TripModel(
      id: 'trip-01',
      panchayatId: 'chengalpattu-panchayat-01',
      tripCode: 'TRP-CGL-101',
      vehicleId: 'veh-01',
      vehicleNumber: 'TN-19-SV-1042',
      driverId: 'drv-01',
      driverName: 'Madan Kumar',
      collectionLocation: 'Ward 4, Chengalpattu',
      collectionLat: 12.6921,
      collectionLng: 79.9760,
      disposalLocationId: 'disp-01',
      disposalLocationName: 'Chengalpattu FSTP & STP Plant',
      scheduledAt: now,
      status: TripStatus.completed,
      instructions: 'Dispose inside geofence.',
      progressPercent: 100,
      disposalPhotoUrl: 'live-scanner://TN-19-SV-1042/1234',
      mlVerified: true,
      mlLabels: 'Sewage Tanker Vehicle (91%)',
      mlConfidence: 0.91,
    );
    final tRound = TripModel.fromJson(trip.toJson());
    expect(tRound.collectionLat, 12.6921);
    expect(tRound.mlVerified, isTrue);
    expect(tRound.disposalPhotoUrl, 'live-scanner://TN-19-SV-1042/1234');
  });

  testWidgets('Panchayat Admin Demo sign-in requires valid ID & password',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final store = PanchayatAdminStore();
    await tester.pumpWidget(PanchayatAdminApp(store: store));
    expect(find.text('Sign In'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'CGL-ADMIN-01');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.textContaining('TN-19-SV-1042'), findsWidgets);
    expect(find.textContaining('TRP-CGL-101'), findsWidgets);
  });
}
