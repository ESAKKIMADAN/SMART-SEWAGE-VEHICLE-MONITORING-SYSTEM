import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ssvms_web_gate/services/web_gate_controller.dart';
import 'package:ssvms_web_gate/web_gate_app.dart';
import 'package:super_admin/models/models.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'Web Gate enforces ID+Password, single Super Admin, and Super-Admin-created Panchayat Admins',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final prefs = await SharedPreferences.getInstance();
    final controller = WebGateController(prefs: prefs, useSupabase: false);

    await tester.pumpWidget(WebGateApp(controller: controller));

    // Rejects invalid credentials
    await tester.enterText(find.byType(TextField).at(0), 'UNKNOWN-ID');
    await tester.enterText(find.byType(TextField).at(1), 'wrongpass');
    await tester.tap(find.text('Sign In with ID & Password'));
    await tester.pumpAndSettle();
    expect(controller.activeRole, GatePortalRole.none);
    expect(find.textContaining('Account not found'), findsOneWidget);

    // 1) Sign in as the SINGLE Super Admin
    await tester.enterText(find.byType(TextField).at(0), 'SUPER-ADMIN');
    await tester.enterText(find.byType(TextField).at(1), 'superadmin123');
    await tester.tap(find.text('Sign In with ID & Password'));
    await tester.pumpAndSettle();

    expect(controller.activeRole, GatePortalRole.superAdmin);
    expect(find.textContaining('Chengalpattu'), findsWidgets);

    // Super Admin creates a new Panchayat + Panchayat Admin ID & Password
    await controller.superAdminStore!.createPanchayat(
      const Panchayat(
        id: 'p-madurantakam',
        name: 'Madurantakam Panchayat',
        district: 'Chengalpattu',
        contactName: 'K. Selvam',
      ),
    );
    final err = await controller.superAdminStore!.provisionPanchayatAdmin(
      panchayatId: 'p-madurantakam',
      loginId: 'MDR-ADMIN-03',
      email: 'mdr@ssvms.gov.in',
      password: 'mdrpass123',
      fullName: 'K. Selvam',
    );
    expect(err, isNull);

    // Sign out back to Unified Web Gate
    await controller.signOut();
    await tester.pumpAndSettle();
    expect(controller.activeRole, GatePortalRole.none);

    // 2) New Panchayat Admin created by Super Admin can log in immediately with ID & Password
    await tester.enterText(find.byType(TextField).at(0), 'MDR-ADMIN-03');
    await tester.enterText(find.byType(TextField).at(1), 'mdrpass123');
    await tester.tap(find.text('Sign In with ID & Password'));
    await tester.pumpAndSettle();

    expect(controller.activeRole, GatePortalRole.panchayatAdmin);
    expect(find.textContaining('Madurantakam Panchayat'), findsWidgets);
    expect(find.textContaining('K. Selvam'), findsWidgets);

    // Sign out and verify default seeded Panchayat Admin ID CGL-ADMIN-01 works too
    await controller.signOut();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'CGL-ADMIN-01');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.tap(find.text('Sign In with ID & Password'));
    await tester.pumpAndSettle();

    expect(controller.activeRole, GatePortalRole.panchayatAdmin);
    expect(find.textContaining('TN-19-SV-1042'), findsWidgets);
    expect(find.textContaining('TRP-CGL-101'), findsWidgets);
  });
}
