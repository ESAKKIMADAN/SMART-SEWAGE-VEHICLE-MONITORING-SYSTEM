import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ssvms_web_gate/services/web_gate_controller.dart';
import 'package:ssvms_web_gate/web_gate_app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Web Gate routes into Panchayat Admin and Super Admin on one host',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final prefs = await SharedPreferences.getInstance();
    final controller = WebGateController(prefs: prefs);

    await tester.pumpWidget(WebGateApp(controller: controller));

    // Verify unified gate shows both portals
    expect(find.text('Panchayat Admin'), findsOneWidget);
    expect(find.text('Super Admin'), findsOneWidget);
    expect(find.text('Enter Panchayat Admin Portal (Demo)'), findsOneWidget);

    // 1) Enter Panchayat Admin Demo Portal
    await tester.tap(find.text('Enter Panchayat Admin Portal (Demo)'));
    await tester.pumpAndSettle();

    expect(controller.activeRole, GatePortalRole.panchayatAdmin);
    expect(find.textContaining('TN-19-SV-1042'), findsWidgets);
    expect(find.textContaining('TRP-CGL-101'), findsWidgets);

    // Sign out back to Unified Web Gate via store/controller
    await controller.signOut();
    await tester.pumpAndSettle();

    expect(controller.activeRole, GatePortalRole.none);
    expect(find.text('Select Access Role'), findsOneWidget);

    // 2) Switch to Super Admin role and enter Super Admin Demo Portal
    await tester.tap(find.text('Super Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Enter Super Admin Portal (Demo)'), findsOneWidget);

    await tester.tap(find.text('Enter Super Admin Portal (Demo)'));
    await tester.pumpAndSettle();

    expect(controller.activeRole, GatePortalRole.superAdmin);
    expect(find.textContaining('Chengalpattu'), findsWidgets);

    // Sign out back to Unified Web Gate
    await controller.signOut();
    await tester.pumpAndSettle();
    expect(controller.activeRole, GatePortalRole.none);
  });
}
