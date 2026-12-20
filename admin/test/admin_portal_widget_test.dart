import 'package:admin/app.dart';
import 'package:admin/pages/fleet_management/fleet_management_page.dart';
import 'package:admin/pages/payments/payments_page.dart';
import 'package:admin/pages/trip_history/trip_history_page.dart';
import 'package:admin/services/panchayat_admin_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpDesktopPortal(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const PanchayatAdminApp());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'dashboard navigates to read-only payments without trip assignment',
    (tester) async {
      await pumpDesktopPortal(tester);

      expect(find.text('Total Vehicles'), findsOneWidget);
      expect(find.text('Active Trips'), findsOneWidget);
      expect(find.text('Trip Assignment'), findsNothing);
      expect(find.text('Fleet & Driver Management'), findsOneWidget);
      expect(find.text('Vehicle Management'), findsNothing);
      expect(find.text('Driver Management'), findsNothing);

      await tester.tap(find.text('Payment Details').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('TEST DATA ONLY'), findsOneWidget);
      expect(find.text('Download Excel-compatible CSV'), findsOneWidget);
      expect(find.text('Total Revenue'), findsWidgets);
      expect(find.text('Unavailable'), findsWidgets);
      expect(find.text('Mark as Paid'), findsNothing);
    },
  );

  testWidgets('vehicle registration requires details and creates a login ID', (
    tester,
  ) async {
    await pumpDesktopPortal(tester);
    await tester.tap(find.text('Fleet & Driver Management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Vehicle'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Murugan Sanitation Services').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'TN19NEW1');
    await tester.enterText(find.byType(TextFormField).at(3), 'Demo Driver');
    await tester.enterText(find.byType(TextFormField).at(4), '9876543210');
    await tester.enterText(find.byType(TextFormField).at(5), 'Vehicle yard');

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Vehicle').last);
    await tester.pumpAndSettle();

    expect(find.text('TN19NEW1'), findsWidgets);
    expect(find.text('Password setup required'), findsWidgets);
  });

  testWidgets('fleet management switches between vehicles and drivers', (
    tester,
  ) async {
    await pumpDesktopPortal(tester);
    await tester.tap(find.text('Fleet & Driver Management'));
    await tester.pumpAndSettle();

    expect(find.text('Search by Reg. No., owner, driver...'), findsOneWidget);
    await tester.tap(find.text('Drivers'));
    await tester.pumpAndSettle();
    expect(find.text('Search driver, licence, vehicle...'), findsOneWidget);
    expect(find.text('Add Driver'), findsOneWidget);

    await tester.tap(find.text('Vehicles'));
    await tester.pumpAndSettle();
    expect(find.text('Search by Reg. No., owner, driver...'), findsOneWidget);
  });

  testWidgets('owners are managed from the fleet Owners tab', (tester) async {
    await pumpDesktopPortal(tester);
    await tester.tap(find.text('Fleet & Driver Management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Owners'));
    await tester.pumpAndSettle();

    expect(find.text('Add Owner'), findsOneWidget);
    expect(find.text('Owner Management'), findsNothing);
    expect(find.text('Murugan Sanitation Services'), findsWidgets);

    await tester.tap(find.text('Add Owner'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'New Sample Owner',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Test Contact');
    await tester.enterText(find.byType(TextFormField).at(2), '9876543210');
    await tester.enterText(
      find.byType(TextFormField).at(3),
      'owner@example.test',
    );
    await tester.enterText(find.byType(TextFormField).at(4), 'Sample address');
    await tester.enterText(find.byType(TextFormField).at(5), 'TEST-OWNER-001');

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Owner').last);
    await tester.pumpAndSettle();

    expect(find.text('New Sample Owner'), findsOneWidget);
    expect(find.text('TEST-OWNER-001'), findsOneWidget);
  });

  testWidgets('payment and owner views fit a mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = PanchayatAdminStore();
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: PaymentsPage(store: store)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FleetManagementPage(
              store: store,
              initialSection: FleetManagementSection.owners,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add Owner'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TripHistoryPage(store: store),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('FSTP registration records the site login ID', (tester) async {
    await pumpDesktopPortal(tester);
    await tester.tap(find.text('FSTP / Disposal Sites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Disposal Point'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Test FSTP');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Maraimalai Nagar',
    );
    await tester.enterText(find.byType(TextFormField).at(5), 'Test Security');
    await tester.enterText(find.byType(TextFormField).at(6), '9876543212');
    await tester.enterText(find.byType(TextFormField).at(8), 'FSTP-NEW-01');

    await tester.tap(
      find.widgetWithText(ElevatedButton, 'Add FSTP / Disposal Site'),
    );
    await tester.pumpAndSettle();

    expect(find.text('FSTP-NEW-01'), findsOneWidget);
    expect(find.text('Password setup required'), findsWidgets);
  });
}
