/// Master-data models read from the shared database.
///
/// Column names follow the shared Supabase schema
/// (`shared/supabase/unified_setup.sql`): `disposal_locations` is the FSTP
/// site, `vehicles` is the registered-vehicle table, `trips` is the Driver
/// app's trip.

DateTime? _dt(dynamic v) =>
    v == null ? null : DateTime.parse(v.toString()).toUtc();

/// An FSTP / disposal site (row of `disposal_locations`).
///
/// [tariffPaise] is the amount a driver must pay per visit. It is set by the
/// Admin portal and only READ here - the security guard cannot change it.
class FstpSite {
  const FstpSite({
    required this.id,
    required this.panchayatId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.securityName,
    required this.securityPhone,
    required this.loginId,
    this.tariffPaise,
    this.tariffUpdatedAt,
    this.isOperational = true,
    this.loginEnabled = true,
  });

  final String id;
  final String panchayatId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String securityName;
  final String securityPhone;
  final String loginId;

  /// Admin-set payment per visit, in paise. null = Admin has not set it yet.
  final int? tariffPaise;
  final DateTime? tariffUpdatedAt;
  final bool isOperational;
  final bool loginEnabled;

  FstpSite copyWith({
    int? tariffPaise,
    bool clearTariff = false,
    DateTime? tariffUpdatedAt,
    bool? isOperational,
    bool? loginEnabled,
  }) {
    return FstpSite(
      id: id,
      panchayatId: panchayatId,
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      securityName: securityName,
      securityPhone: securityPhone,
      loginId: loginId,
      tariffPaise: clearTariff ? null : (tariffPaise ?? this.tariffPaise),
      tariffUpdatedAt: tariffUpdatedAt ?? this.tariffUpdatedAt,
      isOperational: isOperational ?? this.isOperational,
      loginEnabled: loginEnabled ?? this.loginEnabled,
    );
  }

  factory FstpSite.fromRow(Map<String, dynamic> r) => FstpSite(
        id: r['id'].toString(),
        panchayatId: (r['panchayat_id'] ?? '').toString(),
        name: (r['name'] ?? '').toString(),
        address: (r['address'] ?? '').toString(),
        latitude: (r['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (r['longitude'] as num?)?.toDouble() ?? 0,
        securityName: (r['contact_person'] ?? '').toString(),
        securityPhone: (r['contact_number'] ?? '').toString(),
        loginId: (r['login_id'] ?? '').toString(),
        tariffPaise: (r['tariff_amount_paise'] as num?)?.toInt(),
        tariffUpdatedAt: _dt(r['tariff_updated_at']),
        isOperational: (r['is_operational'] as bool?) ?? true,
        loginEnabled: (r['login_enabled'] as bool?) ?? true,
      );
}

/// The signed-in security user. Sees ONLY [site].
class FstpSession {
  const FstpSession({
    required this.site,
    required this.userId,
    required this.loginId,
    required this.displayName,
  });

  final FstpSite site;
  final String userId;
  final String loginId;
  final String displayName;

  FstpSession withSite(FstpSite s) => FstpSession(
        site: s,
        userId: userId,
        loginId: loginId,
        displayName: displayName,
      );
}

/// A registered vehicle (row of `vehicles`) with its owner and driver.
class RegisteredVehicle {
  const RegisteredVehicle({
    required this.id,
    required this.panchayatId,
    required this.registrationNumber,
    required this.vehicleType,
    required this.capacityLitres,
    required this.ownerName,
    required this.ownerPhone,
    required this.driverName,
    required this.driverPhone,
    required this.status,
    this.loginEnabled = true,
  });

  final String id;
  final String panchayatId;
  final String registrationNumber;
  final String vehicleType;
  final int capacityLitres;
  final String ownerName;
  final String ownerPhone;
  final String driverName;
  final String driverPhone;

  /// Admin vehicle status: available, assigned, onTrip, maintenance, inactive.
  final String status;
  final bool loginEnabled;

  /// Deactivated by Admin: blocked at the gate.
  bool get isDeactivated => !loginEnabled || status.toLowerCase() == 'inactive';
  bool get inMaintenance => status.toLowerCase() == 'maintenance';

  factory RegisteredVehicle.fromRow(Map<String, dynamic> r) {
    final drvName = (r['driver_name'] ?? '').toString().trim();
    final assigned = (r['assigned_driver_name'] ?? '').toString().trim();
    return RegisteredVehicle(
      id: r['id'].toString(),
      panchayatId: (r['panchayat_id'] ?? '').toString(),
      registrationNumber: (r['registration_number'] ?? '').toString(),
      vehicleType: (r['vehicle_type'] ?? '').toString(),
      capacityLitres: (r['capacity_litres'] as num?)?.toInt() ?? 0,
      ownerName: (r['owner_name'] ?? '').toString(),
      ownerPhone: (r['owner_phone'] ?? '').toString(),
      driverName: drvName.isNotEmpty ? drvName : assigned,
      driverPhone: (r['driver_phone'] ?? '').toString(),
      status: (r['status'] ?? 'available').toString(),
      loginEnabled: (r['login_enabled'] as bool?) ?? true,
    );
  }
}

/// The Driver app's trip for a vehicle heading to this FSTP.
///
/// When payment succeeds the FSTP app closes this trip, so the driver's app
/// closes automatically after payment.
class OpenTrip {
  const OpenTrip({
    required this.id,
    required this.tripCode,
    required this.vehicleNumber,
    required this.status,
    required this.disposalLocationId,
    this.driverName = '',
  });

  final String id;
  final String tripCode;
  final String vehicleNumber;
  final String status;
  final String disposalLocationId;
  final String driverName;

  bool get isClosed {
    final s = status.toLowerCase();
    return s == 'completed' || s == 'cancelled';
  }

  OpenTrip copyWith({String? status}) => OpenTrip(
        id: id,
        tripCode: tripCode,
        vehicleNumber: vehicleNumber,
        status: status ?? this.status,
        disposalLocationId: disposalLocationId,
        driverName: driverName,
      );

  factory OpenTrip.fromRow(Map<String, dynamic> r) => OpenTrip(
        id: r['id'].toString(),
        tripCode: (r['trip_code'] ?? '').toString(),
        vehicleNumber: (r['vehicle_number'] ?? '').toString(),
        status: (r['status'] ?? '').toString(),
        disposalLocationId: (r['disposal_location_id'] ?? '').toString(),
        driverName: (r['driver_name'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'trip_code': tripCode,
        'vehicle_number': vehicleNumber,
        'status': status,
        'disposal_location_id': disposalLocationId,
        'driver_name': driverName,
      };
}
