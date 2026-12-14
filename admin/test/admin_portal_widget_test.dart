import 'package:admin/app.dart';
import 'package:panchayat_admin/app.dart';
import 'package:panchayat_admin/core/theme/app_theme.dart';
import 'package:panchayat_admin/services/panchayat_admin_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpDesktopPortal(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const PanchayatAdminApp());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme(),
        home: PanchayatAdminShell(store: PanchayatAdminStore()),
      ),
    );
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

      expect(
        find.text(
          'TEST DATA — Payment records are illustrative. This is a read-only view; admins cannot mark payments as paid.',
        ),
        findsOneWidget,
      );
      expect(find.text('Download Excel-compatible CSV'), findsOneWidget);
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

    await tester.enterText(find.byType(TextFormField).at(0), 'TN19NEW1');
    await tester.enterText(find.byType(TextFormField).at(3), 'Demo Owner');
    await tester.enterText(find.byType(TextFormField).at(4), '9876543210');
    await tester.enterText(
      find.byType(TextFormField).at(6),
      'Maraimalai Nagar',
    );
    await tester.enterText(find.byType(TextFormField).at(7), 'Demo Driver');
    await tester.enterText(find.byType(TextFormField).at(8), '9876543211');
    await tester.enterText(find.byType(TextFormField).at(9), 'Vehicle yard');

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
