// Models mirror the Supabase tables created by vehicle/supabase/schema.sql.
// Enum values are stored by the driver app as the enum `.name` (e.g. "inTransit").

T _byName<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final v in values) {
    if (v.name == raw) return v;
  }
  return fallback;
}

DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
double? _dbl(Object? v) => v == null ? null : (v as num).toDouble();

enum PanchayatStatus {
  active('Active'),
  suspended('Suspended');

  const PanchayatStatus(this.label);
  final String label;
}

enum VehicleStatus {
  available('Available'),
  assigned('Assigned'),
  onTrip('On Trip'),
  maintenance('Maintenance'),
  inactive('Inactive');

  const VehicleStatus(this.label);
  final String label;
}

enum TripStatus {
  assigned('Assigned'),
  started('Started'),
  collectionCompleted('Collection Completed'),
  inTransit('In Transit'),
  disposalPending('Disposal Pending'),
  completed('Completed'),
  cancelled('Cancelled');

  const TripStatus(this.label);
  final String label;

  bool get isOngoing => this != completed && this != cancelled;
}

enum Verification {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  const Verification(this.label);
  final String label;
}

enum AlertType {
  unexpectedStoppage('Unexpected Vehicle Stoppage'),
  unauthorisedDisposal('Unauthorised Disposal Attempt'),
  tripDelay('Trip Delay'),
  missingDisposalPhoto('Missing Disposal Photograph'),
  gpsSignalLoss('GPS Signal Loss'),
  maintenanceReminder('Vehicle Maintenance Reminder'),
  unusualDeviation('Unusual Trip Deviation');

  const AlertType(this.label);
  final String label;
}

enum AlertSeverity {
  critical('Critical'),
  warning('Warning'),
  information('Information');

  const AlertSeverity(this.label);
  final String label;
}

class Panchayat {
  const Panchayat({
    required this.id,
    required this.name,
    required this.district,
    this.status = PanchayatStatus.active,
    this.contactName = '',
    this.contactPhone = '',
    this.contactEmail = '',
    this.adminLoginId = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String district;
  final PanchayatStatus status;
  final String contactName;
  final String contactPhone;
  final String contactEmail;
  final String adminLoginId;
  final DateTime? createdAt;

  factory Panchayat.fromMap(Map<String, dynamic> m) => Panchayat(
        id: m['id'] as String,
        name: m['name'] as String,
        district: (m['district'] ?? '') as String,
        status: _byName(PanchayatStatus.values, m['status'], PanchayatStatus.active),
        contactName: (m['contact_name'] ?? '') as String,
        contactPhone: (m['contact_phone'] ?? '') as String,
        contactEmail: (m['contact_email'] ?? '') as String,
        adminLoginId: (m['admin_login_id'] ?? '') as String,
        createdAt: _date(m['created_at']),
      );

  /// Columns written on insert/update (created_at is set by the database).
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'district': district,
        'status': status.name,
        'contact_name': contactName,
        'contact_phone': contactPhone,
        'contact_email': contactEmail,
        'admin_login_id': adminLoginId,
      };

  Panchayat copyWith({
    String? name,
    String? district,
    PanchayatStatus? status,
    String? contactName,
    String? contactPhone,
    String? contactEmail,
    String? adminLoginId,
  }) =>
      Panchayat(
        id: id,
        name: name ?? this.name,
        district: district ?? this.district,
        status: status ?? this.status,
        contactName: contactName ?? this.contactName,
        contactPhone: contactPhone ?? this.contactPhone,
        contactEmail: contactEmail ?? this.contactEmail,
        adminLoginId: adminLoginId ?? this.adminLoginId,
        createdAt: createdAt,
      );
}

/// A Panchayat Admin login account provisioned exclusively by the Super Admin.
class PanchayatAdminAccount {
  const PanchayatAdminAccount({
    required this.panchayatId,
    required this.loginId,
    required this.email,
    required this.fullName,
    this.password = '',
  });

  final String panchayatId;
  final String loginId;
  final String email;
  final String fullName;
  final String password;

  factory PanchayatAdminAccount.fromMap(Map<String, dynamic> m) => PanchayatAdminAccount(
        panchayatId: (m['panchayat_id'] ?? '') as String,
        loginId: (m['login_id'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        fullName: (m['full_name'] ?? '') as String,
        password: (m['password'] ?? '') as String,
      );

  Map<String, dynamic> toMap({bool includePassword = false}) => {
        'panchayat_id': panchayatId,
        'login_id': loginId,
        'email': email,
        'full_name': fullName,
        if (includePassword) 'password': password,
      };
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.panchayatId,
    required this.registrationNumber,
    required this.vehicleType,
    required this.capacityLitres,
    required this.ownerName,
    this.assignedDriverName,
    this.insuranceExpiry,
    this.fitnessExpiry,
    required this.status,
    this.lat,
    this.lng,
    this.lastLocationUpdate,
  });

  final String id;
  final String panchayatId;
  final String registrationNumber;
  final String vehicleType;
  final int capacityLitres;
  final String ownerName;
  final String? assignedDriverName;
  final DateTime? insuranceExpiry;
  final DateTime? fitnessExpiry;
  final VehicleStatus status;
  final double? lat;
  final double? lng;
  final DateTime? lastLocationUpdate;

  bool get hasLocation => lat != null && lng != null;

  bool isGpsStale(DateTime now, int staleMinutes) =>
      lastLocationUpdate == null || now.difference(lastLocationUpdate!).inMinutes >= staleMinutes;

  /// True if insurance or fitness expires within [days] days (or already expired).
  bool documentsExpiring(DateTime now, {int days = 30}) {
    final limit = now.add(Duration(days: days));
    return (insuranceExpiry?.isBefore(limit) ?? false) || (fitnessExpiry?.isBefore(limit) ?? false);
  }

  factory Vehicle.fromMap(Map<String, dynamic> m) => Vehicle(
        id: m['id'] as String,
        panchayatId: m['panchayat_id'] as String,
        registrationNumber: m['registration_number'] as String,
        vehicleType: (m['vehicle_type'] ?? '') as String,
        capacityLitres: ((m['capacity_litres'] ?? 0) as num).toInt(),
        ownerName: (m['owner_name'] ?? '') as String,
        assignedDriverName: m['assigned_driver_name'] as String?,
        insuranceExpiry: _date(m['insurance_expiry']),
        fitnessExpiry: _date(m['fitness_expiry']),
        status: _byName(VehicleStatus.values, m['status'], VehicleStatus.available),
        lat: _dbl(m['last_known_lat']),
        lng: _dbl(m['last_known_lng']),
        lastLocationUpdate: _date(m['last_location_update']),
      );
}

class Trip {
  const Trip({
    required this.id,
    required this.panchayatId,
    required this.tripCode,
    required this.vehicleNumber,
    required this.driverName,
    required this.collectionLocation,
    required this.disposalLocationName,
    required this.scheduledAt,
    this.startedAt,
    this.completedAt,
    required this.status,
    this.progressPercent = 0,
    this.disposalPhotoPath,
    this.photoTimestamp,
    this.photoLat,
    this.photoLng,
    this.mlVerified = false,
    this.mlLabels = '',
    this.mlConfidence = 0,
    this.verification = Verification.pending,
    this.verificationRemarks = '',
  });

  final String id;
  final String panchayatId;
  final String tripCode;
  final String vehicleNumber;
  final String driverName;
  final String collectionLocation;
  final String disposalLocationName;
  final DateTime scheduledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final TripStatus status;
  final int progressPercent;

  /// Storage path inside disposal-photos bucket OR `live-scanner://...` token.
  final String? disposalPhotoPath;
  final DateTime? photoTimestamp;
  final double? photoLat;
  final double? photoLng;
  final bool mlVerified;
  final String mlLabels;
  final double mlConfidence;
  final Verification verification;
  final String verificationRemarks;

  bool get hasPhoto =>
      (disposalPhotoPath != null && disposalPhotoPath!.isNotEmpty) || mlVerified;

  factory Trip.fromMap(Map<String, dynamic> m) => Trip(
        id: m['id'] as String,
        panchayatId: m['panchayat_id'] as String,
        tripCode: m['trip_code'] as String,
        vehicleNumber: (m['vehicle_number'] ?? '') as String,
        driverName: (m['driver_name'] ?? '') as String,
        collectionLocation: (m['collection_location'] ?? '') as String,
        disposalLocationName: (m['disposal_location_name'] ?? '') as String,
        scheduledAt: _date(m['scheduled_at']) ?? DateTime.now(),
        startedAt: _date(m['started_at']),
        completedAt: _date(m['completed_at']),
        status: _byName(TripStatus.values, m['status'], TripStatus.assigned),
        progressPercent: ((m['progress_percent'] ?? 0) as num).toInt(),
        disposalPhotoPath: m['disposal_photo_url'] as String?,
        photoTimestamp: _date(m['photo_timestamp']),
        photoLat: _dbl(m['photo_lat']),
        photoLng: _dbl(m['photo_lng']),
        mlVerified: (m['ml_verified'] ?? false) as bool,
        mlLabels: (m['ml_labels'] ?? '') as String,
        mlConfidence: _dbl(m['ml_confidence']) ?? 0,
        verification: _byName(Verification.values, m['verification_status'], Verification.pending),
        verificationRemarks: (m['verification_remarks'] ?? '') as String,
      );
}

class AlertItem {
  const AlertItem({
    required this.id,
    required this.panchayatId,
    required this.type,
    required this.severity,
    required this.vehicleNumber,
    this.tripCode,
    required this.driverName,
    required this.message,
    required this.createdAt,
    this.isResolved = false,
    this.resolutionRemarks = '',
    this.resolvedAt,
  });

  final String id;
  final String panchayatId;
  final AlertType type;
  final AlertSeverity severity;
  final String vehicleNumber;
  final String? tripCode;
  final String driverName;
  final String message;
  final DateTime createdAt;
  final bool isResolved;
  final String resolutionRemarks;
  final DateTime? resolvedAt;

  factory AlertItem.fromMap(Map<String, dynamic> m) => AlertItem(
        id: m['id'] as String,
        panchayatId: m['panchayat_id'] as String,
        type: _byName(AlertType.values, m['type'], AlertType.unexpectedStoppage),
        severity: _byName(AlertSeverity.values, m['severity'], AlertSeverity.warning),
        vehicleNumber: (m['vehicle_number'] ?? '') as String,
        tripCode: m['trip_code'] as String?,
        driverName: (m['driver_name'] ?? '') as String,
        message: (m['message'] ?? '') as String,
        createdAt: _date(m['created_at']) ?? DateTime.now(),
        isResolved: (m['is_resolved'] ?? false) as bool,
        resolutionRemarks: (m['resolution_remarks'] ?? '') as String,
        resolvedAt: _date(m['resolved_at']),
      );

  AlertItem resolved(String remarks) => AlertItem(
        id: id,
        panchayatId: panchayatId,
        type: type,
        severity: severity,
        vehicleNumber: vehicleNumber,
        tripCode: tripCode,
        driverName: driverName,
        message: message,
        createdAt: createdAt,
        isResolved: true,
        resolutionRemarks: remarks,
        resolvedAt: DateTime.now(),
      );
}
