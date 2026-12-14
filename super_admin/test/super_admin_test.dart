import 'package:flutter_test/flutter_test.dart';
import 'package:super_admin/models/models.dart';
import 'package:super_admin/services/demo_repository.dart';
import 'package:super_admin/services/store.dart';

void main() {
  test('Trip parses the status names written by the driver app', () {
    final t = Trip.fromMap({
      'id': 't1',
      'panchayat_id': 'p1',
      'trip_code': 'TRP-1',
      'status': 'inTransit',
      'scheduled_at': '2026-12-01T10:00:00Z',
      'verification_status': 'approved',
      'disposal_photo_url': 'p1/t1.jpg',
    });
    expect(t.status, TripStatus.inTransit);
    expect(t.verification, Verification.approved);
    expect(t.hasPhoto, isTrue);
  });

  test('Unknown values fall back safely instead of crashing', () {
    final a = AlertItem.fromMap({
      'id': 'a1',
      'panchayat_id': 'p1',
      'type': 'somethingNew',
      'severity': 'weird',
    });
    expect(a.type, AlertType.unexpectedStoppage);
    expect(a.severity, AlertSeverity.warning);
  });

  test('Store loads demo data and resolving an alert lowers the open count', () async {
    final store = SuperAdminStore(DemoRepository());
    await store.refresh();
    expect(store.panchayats, isNotEmpty);
    final before = store.openAlerts;
    final open = store.alerts.firstWhere((a) => !a.isResolved);
    final err = await store.resolveAlert(open.id, 'Checked');
    expect(err, isNull);
    expect(store.openAlerts, before - 1);
    store.dispose();
  });

  test('Adding a Panchayat appears in the list', () async {
    final store = SuperAdminStore(DemoRepository());
    await store.refresh();
    final n = store.panchayats.length;
    await store.createPanchayat(const Panchayat(id: 'p-new', name: 'New', district: 'D'));
    expect(store.panchayats.length, n + 1);

    final err = await store.provisionPanchayatAdmin(
      panchayatId: 'p-new',
      loginId: 'NEW-ADMIN-01',
      email: 'newadmin@ssvms.gov.in',
      password: 'pass1234',
      fullName: 'New Officer',
    );
    expect(err, isNull);
    expect(store.adminAccountFor('p-new')?.loginId, 'NEW-ADMIN-01');

    // Enforces single Super Admin account rule
    final dupErr = await store.provisionPanchayatAdmin(
      panchayatId: 'p-new',
      loginId: DemoRepository.superAdminLoginId,
      email: 'dup@ssvms.gov.in',
      password: 'pass1234',
      fullName: 'Dup',
    );
    expect(dupErr, isNotNull);
    store.dispose();
  });
}
