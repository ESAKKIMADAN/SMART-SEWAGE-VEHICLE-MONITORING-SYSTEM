import '../models/models.dart';
import 'repository.dart';

/// In-memory sample data so the site can be demonstrated without Supabase.
class DemoRepository implements SuperAdminRepository {
  DemoRepository() {
    final now = DateTime.now();
    _panchayats = [
      const Panchayat(
        id: 'chengalpattu-panchayat-01',
        name: 'Chengalpattu / Maraimalai Nagar',
        district: 'Chengalpattu',
        contactName: 'Santhosh Kumar',
        contactPhone: '+91 94430 11204',
        contactEmail: 'admin@chengalpattu.gov.in',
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
          vehicleType: 'Vacuum Suction Tanker',
          capacityLitres: 6000,
          ownerName: reg == 'TN-19-SV-1042' ? 'K. Murugan (Chengalpattu Fleet)' : 'Owner of $reg',
          assignedDriverName: driver,
          insuranceExpiry: now.add(Duration(days: insDays)),
          fitnessExpiry: now.add(const Duration(days: 300)),
          status: s,
          lat: lat,
          lng: lng,
          lastLocationUpdate: lat == null ? null : now.subtract(Duration(minutes: minsAgo)),
        );

    _vehicles = [
      v('veh-01', 'chengalpattu-panchayat-01', 'TN-19-SV-1042', VehicleStatus.assigned, 'Madan Kumar', 12.6995, 79.9685, 1),
      v('veh-02', 'chengalpattu-panchayat-01', 'TN-19-SV-1043', VehicleStatus.onTrip, 'Senthil Nathan', 12.8012, 80.0290, 2),
      v('v3', 'chengalpattu-panchayat-01', 'TN 19 CD 3456', VehicleStatus.maintenance, null, null, null, 0, insDays: 12),
      v('v4', 'p-gdp', 'TN 11 EF 4567', VehicleStatus.onTrip, 'Selvam', 12.8450, 80.0600, 2),
      v('v5', 'p-gdp', 'TN 11 EF 5678', VehicleStatus.assigned, 'Ravi', 12.8400, 80.0580, 45),
      v('v6', 'p-tmb', 'TN 21 GH 6789', VehicleStatus.inactive, null, 12.9200, 80.1200, 300),
    ];

    Trip t(String id, String pid, String code, String veh, String drv, TripStatus s, int hoursAgo,
            {int progress = 0, bool photo = false, bool liveScan = false, Verification ver = Verification.pending}) =>
        Trip(
          id: id,
          panchayatId: pid,
          tripCode: code,
          vehicleNumber: veh,
          driverName: drv,
          collectionLocation: 'Ward ${hoursAgo + 1}, $pid',
          disposalLocationName: pid == 'chengalpattu-panchayat-01'
              ? 'Chengalpattu FSTP & STP Plant'
              : 'Authorised STP Plant',
          scheduledAt: now.subtract(Duration(hours: hoursAgo)),
          startedAt: s == TripStatus.assigned ? null : now.subtract(Duration(hours: hoursAgo)),
          completedAt: s == TripStatus.completed ? now.subtract(Duration(hours: hoursAgo - 1)) : null,
          status: s,
          progressPercent: s == TripStatus.completed ? 100 : progress,
          disposalPhotoPath: liveScan ? 'live-scanner://$veh/1796000000000' : (photo ? 'demo/$id.jpg' : null),
          photoTimestamp: (photo || liveScan) ? now.subtract(Duration(hours: hoursAgo - 1)) : null,
          photoLat: (photo || liveScan) ? 12.6819 : null,
          photoLng: (photo || liveScan) ? 79.9888 : null,
          mlVerified: photo || liveScan,
          mlLabels: liveScan ? 'Sewage Tanker Vehicle (91%), Heavy Truck' : '',
          mlConfidence: liveScan ? 0.91 : 0,
          verification: ver,
        );

    _trips = [
      t('trip-01', 'chengalpattu-panchayat-01', 'TRP-CGL-101', 'TN-19-SV-1042', 'Madan Kumar', TripStatus.assigned, 0, progress: 0),
      t('trip-00', 'chengalpattu-panchayat-01', 'TRP-CGL-098', 'TN-19-SV-1042', 'Madan Kumar', TripStatus.completed, 24,
          liveScan: true, ver: Verification.approved),
      t('trip-03', 'chengalpattu-panchayat-01', 'TRP-CGL-103', 'TN-19-SV-1043', 'Senthil Nathan', TripStatus.inTransit, 1, progress: 65),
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
      a('a2', 'chengalpattu-panchayat-01', AlertType.tripDelay, AlertSeverity.warning, 'TN-19-SV-1043', 'Senthil Nathan',
          'Trip running 25 minutes behind schedule.', 40),
      a('a3', 'p-tmb', AlertType.unauthorisedDisposal, AlertSeverity.critical, 'TN 21 GH 6789', 'Kumar',
          'Disposal photo taken outside authorised geofence.', 4000),
      a('a4', 'chengalpattu-panchayat-01', AlertType.maintenanceReminder, AlertSeverity.information, 'TN-19-SV-1042', 'Madan Kumar',
          'Fitness certificate renewal due within 22 days.', 600, resolved: true),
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
