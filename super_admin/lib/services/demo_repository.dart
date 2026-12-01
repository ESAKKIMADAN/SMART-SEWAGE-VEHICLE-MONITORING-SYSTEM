import '../models/models.dart';
import 'repository.dart';

/// In-memory sample data so the site can be demonstrated without Supabase.
class DemoRepository implements SuperAdminRepository {
  DemoRepository() {
    final now = DateTime.now();
    _panchayats = [
      const Panchayat(
        id: 'p-mmn',
        name: 'Maraimalai Nagar',
        district: 'Chengalpattu',
        contactName: 'Santhosh Kumar',
        contactPhone: '+91 94430 11204',
        contactEmail: 'admin@maraimalainagar.example',
      ),
      const Panchayat(
        id: 'p-gdp',
        name: 'Guduvancheri',
        district: 'Chengalpattu',
        contactName: 'R. Meena',
        contactPhone: '+91 98400 22110',
        contactEmail: 'admin@guduvancheri.example',
      ),
      const Panchayat(
        id: 'p-tmb',
        name: 'Tambaram Rural',
        district: 'Chengalpattu',
        status: PanchayatStatus.suspended,
        contactName: 'K. Arul',
        contactPhone: '+91 97890 33445',
      ),
    ];

    Vehicle v(String id, String pid, String reg, VehicleStatus s, String? driver, double? lat, double? lng,
            int minsAgo, {int insDays = 200}) =>
        Vehicle(
          id: id,
          panchayatId: pid,
          registrationNumber: reg,
          vehicleType: 'Septic Tanker',
          capacityLitres: 6000,
          ownerName: 'Owner of $reg',
          assignedDriverName: driver,
          insuranceExpiry: now.add(Duration(days: insDays)),
          fitnessExpiry: now.add(const Duration(days: 300)),
          status: s,
          lat: lat,
          lng: lng,
          lastLocationUpdate: lat == null ? null : now.subtract(Duration(minutes: minsAgo)),
        );

    _vehicles = [
      v('v1', 'p-mmn', 'TN 19 AB 1234', VehicleStatus.onTrip, 'Murugan', 12.7870, 80.0270, 1),
      v('v2', 'p-mmn', 'TN 19 AB 2345', VehicleStatus.available, null, 12.7650, 80.0300, 3),
      v('v3', 'p-mmn', 'TN 19 CD 3456', VehicleStatus.maintenance, null, null, null, 0, insDays: 12),
      v('v4', 'p-gdp', 'TN 11 EF 4567', VehicleStatus.onTrip, 'Selvam', 12.8450, 80.0600, 2),
      v('v5', 'p-gdp', 'TN 11 EF 5678', VehicleStatus.assigned, 'Ravi', 12.8400, 80.0580, 45),
      v('v6', 'p-tmb', 'TN 21 GH 6789', VehicleStatus.inactive, null, 12.9200, 80.1200, 300),
    ];

    Trip t(String id, String pid, String code, String veh, String drv, TripStatus s, int hoursAgo,
            {int progress = 0, bool photo = false, Verification ver = Verification.pending}) =>
        Trip(
          id: id,
          panchayatId: pid,
          tripCode: code,
          vehicleNumber: veh,
          driverName: drv,
          collectionLocation: 'Ward ${hoursAgo + 1}, $pid',
          disposalLocationName: 'Authorised STP Plant',
          scheduledAt: now.subtract(Duration(hours: hoursAgo)),
          startedAt: s == TripStatus.assigned ? null : now.subtract(Duration(hours: hoursAgo)),
          completedAt: s == TripStatus.completed ? now.subtract(Duration(hours: hoursAgo - 1)) : null,
          status: s,
          progressPercent: s == TripStatus.completed ? 100 : progress,
          disposalPhotoPath: photo ? 'demo/$id.jpg' : null,
          photoTimestamp: photo ? now.subtract(Duration(hours: hoursAgo - 1)) : null,
          photoLat: photo ? 12.80 : null,
          photoLng: photo ? 80.03 : null,
          mlVerified: photo,
          verification: ver,
        );

    _trips = [
      t('t1', 'p-mmn', 'TRP-1001', 'TN 19 AB 1234', 'Murugan', TripStatus.inTransit, 1, progress: 60),
      t('t2', 'p-mmn', 'TRP-1000', 'TN 19 AB 2345', 'Anbu', TripStatus.completed, 6,
          photo: true, ver: Verification.approved),
      t('t3', 'p-mmn', 'TRP-0999', 'TN 19 AB 1234', 'Murugan', TripStatus.completed, 30,
          photo: true, ver: Verification.approved),
      t('t4', 'p-gdp', 'TRP-2001', 'TN 11 EF 4567', 'Selvam', TripStatus.started, 1, progress: 20),
      t('t5', 'p-gdp', 'TRP-2000', 'TN 11 EF 5678', 'Ravi', TripStatus.completed, 8,
          photo: true, ver: Verification.pending),
      t('t6', 'p-gdp', 'TRP-1999', 'TN 11 EF 4567', 'Selvam', TripStatus.cancelled, 50),
      t('t7', 'p-tmb', 'TRP-3000', 'TN 21 GH 6789', 'Kumar', TripStatus.completed, 72,
          photo: true, ver: Verification.rejected),
    ];

    AlertItem a(String id, String pid, AlertType ty, AlertSeverity sv, String veh, String drv, String msg,
            int minsAgo, {bool resolved = false}) =>
        AlertItem(
          id: id,
          panchayatId: pid,
          type: ty,
          severity: sv,
          vehicleNumber: veh,
          driverName: drv,
          message: msg,
          createdAt: now.subtract(Duration(minutes: minsAgo)),
          isResolved: resolved,
          resolutionRemarks: resolved ? 'Checked with driver.' : '',
          resolvedAt: resolved ? now : null,
        );

    _alerts = [
      a('a1', 'p-gdp', AlertType.unexpectedStoppage, AlertSeverity.critical, 'TN 11 EF 4567', 'Selvam',
          'Vehicle stopped for more than 3 minutes during trip.', 12),
      a('a2', 'p-mmn', AlertType.tripDelay, AlertSeverity.warning, 'TN 19 AB 1234', 'Murugan',
          'Trip running 25 minutes behind schedule.', 40),
      a('a3', 'p-tmb', AlertType.unauthorisedDisposal, AlertSeverity.critical, 'TN 21 GH 6789', 'Kumar',
          'Disposal photo taken outside authorised geofence.', 4000),
      a('a4', 'p-mmn', AlertType.maintenanceReminder, AlertSeverity.information, 'TN 19 CD 3456', '-',
          'Insurance expires in 12 days.', 600, resolved: true),
    ];
  }

  late List<Panchayat> _panchayats;
  late List<Vehicle> _vehicles;
  late List<Trip> _trips;
  late List<AlertItem> _alerts;

  @override
  bool get isDemo => true;

  @override
  String get userLabel => 'Aarya (Demo)';

  @override
  Future<String?> signIn(String email, String password) async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<List<Panchayat>> panchayats() async => List.of(_panchayats);

  @override
  Future<void> createPanchayat(Panchayat p) async => _panchayats = [..._panchayats, p];

  @override
  Future<void> updatePanchayat(Panchayat p) async =>
      _panchayats = [for (final x in _panchayats) x.id == p.id ? p : x];

  @override
  Future<List<Vehicle>> vehicles() async => List.of(_vehicles);

  @override
  Future<List<Trip>> trips() async => List.of(_trips);

  @override
  Future<List<AlertItem>> alerts() async => List.of(_alerts);

  @override
  Future<void> resolveAlert(String id, String remarks) async =>
      _alerts = [for (final x in _alerts) x.id == id ? x.resolved(remarks) : x];

  @override
  Future<String?> photoUrl(String storagePath) async => null;

  @override
  void Function() listenForChanges(void Function() onChange) => () {};
}
