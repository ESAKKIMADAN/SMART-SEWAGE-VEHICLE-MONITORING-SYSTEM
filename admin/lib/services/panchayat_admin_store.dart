import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../data/demo_data.dart';
import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/owner_model.dart';
import '../models/payment_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';

/// Abstract repository contract for future Supabase PostgreSQL / Realtime integration.
/// Every query is scoped by [panchayatId] to align with Row Level Security (RLS).
abstract class PanchayatDataRepository {
  String get panchayatId;
  List<VehicleModel> loadVehicles();
  List<OwnerModel> loadOwners();
  List<DriverModel> loadDrivers();
  List<DisposalLocationModel> loadDisposalLocations();
  List<TripModel> loadTrips();
  List<PaymentModel> loadPayments(List<TripModel> trips);
  List<AlertModel> loadAlerts();
}

/// Local demonstration implementation of [PanchayatDataRepository].
class DemoPanchayatRepository implements PanchayatDataRepository {
  DemoPanchayatRepository({this.panchayatId = AppConstants.defaultPanchayatId});

  @override
  final String panchayatId;

  @override
  List<VehicleModel> loadVehicles() => DemoData.buildVehicles(panchayatId);

  @override
  List<OwnerModel> loadOwners() => DemoData.buildOwners(panchayatId);

  @override
  List<DriverModel> loadDrivers() => DemoData.buildDrivers(panchayatId);

  @override
  List<DisposalLocationModel> loadDisposalLocations() =>
      DemoData.buildDisposalLocations(panchayatId);

  @override
  List<TripModel> loadTrips() => DemoData.buildTrips(panchayatId);

  @override
  List<PaymentModel> loadPayments(List<TripModel> trips) =>
      DemoData.buildPayments(panchayatId, trips);

  @override
  List<AlertModel> loadAlerts() => DemoData.buildAlerts(panchayatId);
}

/// Central state store for the Panchayat Admin Portal.
class PanchayatAdminStore extends ChangeNotifier {
  PanchayatAdminStore({PanchayatDataRepository? repository})
      : _repository = repository ?? DemoPanchayatRepository() {
    _vehicles = _repository.loadVehicles();
    _owners = _repository.loadOwners();
    _drivers = _repository.loadDrivers();
    _disposalLocations = _repository.loadDisposalLocations();
    _trips = _repository.loadTrips();
    _payments = _repository.loadPayments(_trips);
    _alerts = _repository.loadAlerts();
    if (const String.fromEnvironment('SUPABASE_URL').isNotEmpty) {
      _loadFromSupabase();
      _syncTimer = Timer.periodic(
        const Duration(seconds: 8),
        (_) => _loadFromSupabase(),
      );
    }
  }

  Timer? _syncTimer;

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadFromSupabase() async {
    try {
      final client = Supabase.instance.client;
      final vRows = await client.from('vehicles').select();
      final dRows = await client.from('disposal_locations').select();
      final tRows = await client.from('trips').select();

      _vehicles = (vRows as List).map<VehicleModel>((r) {
        final m = r as Map<String, dynamic>;
        return VehicleModel(
          id: m['id']?.toString() ?? '',
          panchayatId: m['panchayat_id']?.toString() ?? AppConstants.defaultPanchayatId,
          registrationNumber: m['registration_number']?.toString() ?? '',
          ownerId: '',
          ownerName: m['owner_name']?.toString() ?? 'SSVMS Fleet',
          driverName: m['driver_name']?.toString() ?? 'Driver',
          ownerPhone: '',
          driverPhone: m['driver_phone']?.toString() ?? '',
          parkingLocation: 'Panchayat Yard',
          status: VehicleStatus.available,
          capacityLitres: 5000,
          vehicleType: 'Vacuum Tanker',
          insuranceExpiry: DateTime.now().add(const Duration(days: 365)),
          fitnessExpiry: DateTime.now().add(const Duration(days: 365)),
        );
      }).toList();

      _disposalLocations = (dRows as List).map<DisposalLocationModel>((r) {
        final m = r as Map<String, dynamic>;
        return DisposalLocationModel(
          id: m['id']?.toString() ?? '',
          panchayatId: m['panchayat_id']?.toString() ?? AppConstants.defaultPanchayatId,
          name: m['name']?.toString() ?? '',
          address: m['fstp_code']?.toString() ?? '',
          latitude: (m['latitude'] as num?)?.toDouble() ?? 12.7925,
          longitude: (m['longitude'] as num?)?.toDouble() ?? 80.0258,
          geofenceRadiusMeters: 200,
          contactPerson: 'FSTP Officer',
          contactNumber: '9876543210',
          isOperational: m['is_active'] == true,
          instructions: '',
        );
      }).toList();

      final vehicleById = {for (final v in _vehicles) v.id: v};
      final fstpById = {for (final d in _disposalLocations) d.id: d};

      _trips = (tRows as List).map<TripModel>((r) {
        final m = r as Map<String, dynamic>;
        final vId = m['vehicle_id']?.toString() ?? '';
        final dId = m['disposal_location_id']?.toString() ?? '';
        final matchedVehicle = vehicleById[vId];
        final matchedFstp = fstpById[dId];
        return TripModel(
          id: m['id']?.toString() ?? '',
          tripCode: m['trip_code']?.toString() ?? '',
          panchayatId: AppConstants.defaultPanchayatId,
          vehicleId: vId,
          vehicleNumber:
              m['vehicle_number']?.toString() ??
              matchedVehicle?.registrationNumber ??
              '',
          driverId: m['driver_id']?.toString() ?? '',
          driverName:
              m['driver_name']?.toString() ??
              matchedVehicle?.driverName ??
              '',
          collectionLocation: m['collection_address']?.toString() ?? '',
          disposalLocationId: dId,
          disposalLocationName:
              m['disposal_location_name']?.toString() ??
              matchedFstp?.name ??
              '',
          status: TripStatus.values.first,
          scheduledAt:
              DateTime.tryParse(m['started_at']?.toString() ?? '') ??
              DateTime.now(),
          instructions: '',
          startedAt:
              DateTime.tryParse(m['started_at']?.toString() ?? '') ??
              DateTime.now(),
          completedAt: DateTime.tryParse(m['completed_at']?.toString() ?? ''),
        );
      }).toList();

      _owners = [];
      _drivers = [];
      _payments = [];
      _alerts = [];

      notifyListeners();
    } catch (_) {
      // Keep fallback data if Supabase is unreachable
    }
  }

  final PanchayatDataRepository _repository;

  late List<VehicleModel> _vehicles;
  late List<OwnerModel> _owners;
  late List<DriverModel> _drivers;
  late List<DisposalLocationModel> _disposalLocations;
  late List<TripModel> _trips;
  late List<PaymentModel> _payments;
  late List<AlertModel> _alerts;

  // Settings / Panchayat Info state (UI-only demonstration state)
  String _panchayatName = AppConstants.defaultPanchayatName;
  String _panchayatCode = AppConstants.defaultPanchayatCode;
  String _district = AppConstants.defaultDistrict;
  String _adminName = AppConstants.defaultAdminName;
  String _adminEmail = AppConstants.defaultAdminEmail;
  String _adminPhone = AppConstants.defaultAdminPhone;
  bool _notifyCriticalAlerts = true;
  bool _notifyDisposalPending = true;
  bool _notifyMaintenanceReminders = true;
  bool _notifyDailyDigest = false;

  String get panchayatId => _repository.panchayatId;
  bool get isDemoData => _repository is DemoPanchayatRepository;
  String get panchayatName => _panchayatName;
  String get panchayatCode => _panchayatCode;
  String get district => _district;
  String get adminName => _adminName;
  String get adminEmail => _adminEmail;
  String get adminPhone => _adminPhone;
  bool get notifyCriticalAlerts => _notifyCriticalAlerts;
  bool get notifyDisposalPending => _notifyDisposalPending;
  bool get notifyMaintenanceReminders => _notifyMaintenanceReminders;
  bool get notifyDailyDigest => _notifyDailyDigest;

  List<VehicleModel> get vehicles => List.unmodifiable(_vehicles);
  List<OwnerModel> get owners => List.unmodifiable(_owners);
  List<DriverModel> get drivers => List.unmodifiable(_drivers);
  List<DisposalLocationModel> get disposalLocations =>
      List.unmodifiable(_disposalLocations);
  List<TripModel> get trips => List.unmodifiable(_trips);
  List<PaymentModel> get payments => List.unmodifiable(_payments);
  List<AlertModel> get alerts => List.unmodifiable(_alerts);

  // Dashboard KPI getters
  int get totalVehiclesCount => _vehicles.length;
  int get activeVehiclesCount => _vehicles
      .where((v) =>
          v.status == VehicleStatus.onTrip ||
          v.status == VehicleStatus.assigned)
      .length;
  int get availableVehiclesCount =>
      _vehicles.where((v) => v.status == VehicleStatus.available).length;
  int get totalDriversCount => _drivers.length;
  int get ongoingTripsCount => _trips.where((t) => t.status.isOngoing).length;
  int get completedTripsCount =>
      _trips.where((t) => t.status == TripStatus.completed).length;
  int get completedTripsTodayCount => _trips.where((trip) {
        final completedAt = trip.completedAt;
        return trip.status == TripStatus.completed &&
            completedAt != null &&
            _isToday(completedAt);
      }).length;
  int get paymentsTodayCount =>
      _payments
          .where((payment) =>
              payment.isVerifiedPaid && _isToday(payment.createdAt))
          .length;
  double get paymentsTodayTotal => _payments
      .where((payment) =>
          payment.isVerifiedPaid && _isToday(payment.createdAt))
      .fold(0, (total, payment) => total + payment.amount);
  int get pendingVerificationCount => _trips
      .where((t) =>
          t.hasDisposalPhoto &&
          t.verificationStatus == DisposalVerificationStatus.pending)
      .length;
  int get activeAlertsCount => _alerts.where((a) => !a.isResolved).length;

  // Vehicle CRUD
  void addVehicle(VehicleModel vehicle) {
    _vehicles.insert(0, vehicle);
    notifyListeners();
    if (const String.fromEnvironment('SUPABASE_URL').isNotEmpty) {
      Supabase.instance.client.from('vehicles').insert({
        'registration_number': vehicle.registrationNumber,
        'driver_name': vehicle.driverName,
        'driver_phone': vehicle.driverPhone,
        'owner_name': vehicle.ownerName,
        'pin': '1234',
        'is_active': true,
      }).then((_) => _loadFromSupabase()).catchError((_) {});
    }
  }

  void updateVehicle(VehicleModel updated) {
    final index = _vehicles.indexWhere((v) => v.id == updated.id);
    if (index != -1) {
      _vehicles[index] = updated;
      notifyListeners();
    }
  }

  bool vehicleNumberExists(String registrationNumber, {String? exceptId}) =>
      _vehicles.any((vehicle) =>
          vehicle.id != exceptId &&
          vehicle.registrationNumber.toUpperCase() ==
              registrationNumber.toUpperCase());

  void setVehicleLoginEnabled(String vehicleId, bool enabled) {
    final index = _vehicles.indexWhere((vehicle) => vehicle.id == vehicleId);
    if (index == -1) return;
    _vehicles[index] = _vehicles[index].copyWith(loginEnabled: enabled);
    notifyListeners();
  }

  void requestVehiclePasswordReset(String vehicleId) {
    final index = _vehicles.indexWhere((vehicle) => vehicle.id == vehicleId);
    if (index == -1) return;
    _vehicles[index] =
        _vehicles[index].copyWith(passwordResetRequired: true);
    notifyListeners();
  }

  void deleteVehicle(String vehicleId) {
    _vehicles.removeWhere((v) => v.id == vehicleId);
    for (var i = 0; i < _drivers.length; i++) {
      if (_drivers[i].assignedVehicleId == vehicleId) {
        _drivers[i] = _drivers[i].copyWith(clearAssignedVehicle: true);
      }
    }
    notifyListeners();
  }

  List<VehicleModel> vehiclesForOwner(String ownerId) =>
      _vehicles.where((v) => v.ownerId == ownerId).toList();

  bool ownerRegistrationExists(String registrationDetails, {String? exceptId}) {
    final normalized = registrationDetails.trim().toUpperCase();
    return normalized.isNotEmpty &&
        _owners.any((owner) =>
            owner.id != exceptId &&
            owner.registrationDetails.trim().toUpperCase() == normalized);
  }

  void setOwnerActive(String ownerId, bool isActive) {
    final index = _owners.indexWhere((owner) => owner.id == ownerId);
    if (index == -1) return;
    _owners[index] = _owners[index].copyWith(isActive: isActive);
    notifyListeners();
  }

  List<TripModel> tripsForVehicle(String vehicleId) =>
      _trips.where((t) => t.vehicleId == vehicleId).toList();

  List<TripModel> tripsForDriver(String driverId) =>
      _trips.where((t) => t.driverId == driverId).toList();

  List<TripModel> tripsForDisposalLocation(String locationId) =>
      _trips.where((t) => t.disposalLocationId == locationId).toList();

  // Owner CRUD
  void addOwner(OwnerModel owner) {
    _owners.insert(0, owner);
    notifyListeners();
  }

  void updateOwner(OwnerModel updated) {
    final index = _owners.indexWhere((o) => o.id == updated.id);
    if (index != -1) {
      _owners[index] = updated;
      for (var i = 0; i < _vehicles.length; i++) {
        if (_vehicles[i].ownerId == updated.id) {
          _vehicles[i] = _vehicles[i].copyWith(
            ownerName: updated.name,
            ownerPhone: updated.mobileNumber,
            ownerEmail: updated.email,
            ownerAddress: updated.address,
          );
        }
      }
      notifyListeners();
    }
  }

  // Driver CRUD & Vehicle Assignment
  void addDriver(DriverModel driver) {
    _drivers.insert(0, driver);
    _syncDriverVehicleLink(driver);
    notifyListeners();
  }

  void updateDriver(DriverModel updated) {
    final index = _drivers.indexWhere((d) => d.id == updated.id);
    if (index != -1) {
      _drivers[index] = updated;
      _syncDriverVehicleLink(updated);
      notifyListeners();
    }
  }

  void assignVehicleToDriver({
    required String driverId,
    required String? vehicleId,
  }) {
    final dIdx = _drivers.indexWhere((d) => d.id == driverId);
    if (dIdx == -1) return;

    // Clear previous vehicle link for this driver
    for (var i = 0; i < _vehicles.length; i++) {
      if (_vehicles[i].assignedDriverId == driverId) {
        _vehicles[i] = _vehicles[i].copyWith(clearAssignedDriver: true);
      }
    }

    if (vehicleId == null) {
      _drivers[dIdx] = _drivers[dIdx].copyWith(clearAssignedVehicle: true);
    } else {
      final vIdx = _vehicles.indexWhere((v) => v.id == vehicleId);
      if (vIdx != -1) {
        final vehicle = _vehicles[vIdx];
        final driver = _drivers[dIdx];
        _drivers[dIdx] = driver.copyWith(
          assignedVehicleId: vehicle.id,
          assignedVehicleNumber: vehicle.registrationNumber,
        );
        _vehicles[vIdx] = vehicle.copyWith(
          assignedDriverId: driver.id,
          assignedDriverName: driver.name,
        );
      }
    }
    notifyListeners();
  }

  void _syncDriverVehicleLink(DriverModel driver) {
    if (driver.assignedVehicleId == null) return;
    final vIdx =
        _vehicles.indexWhere((v) => v.id == driver.assignedVehicleId);
    if (vIdx != -1) {
      _vehicles[vIdx] = _vehicles[vIdx].copyWith(
        assignedDriverId: driver.id,
        assignedDriverName: driver.name,
        driverName: driver.name,
        driverPhone: driver.mobileNumber,
      );
    }
  }

  // Disposal Locations CRUD
  void addDisposalLocation(DisposalLocationModel location) {
    _disposalLocations.insert(0, location);
    notifyListeners();
    if (const String.fromEnvironment('SUPABASE_URL').isNotEmpty) {
      final fstpCode = 'FSTP-${DateTime.now().millisecondsSinceEpoch % 10000}';
      Supabase.instance.client.from('disposal_locations').insert({
        'fstp_code': fstpCode,
        'name': location.name,
        'address': location.address,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'pin': '1234',
        'is_active': location.isOperational,
        'is_operational': location.isOperational,
      }).then((_) => _loadFromSupabase()).catchError((_) {});
    }
  }

  void updateDisposalLocation(DisposalLocationModel updated) {
    final index = _disposalLocations.indexWhere((l) => l.id == updated.id);
    if (index != -1) {
      _disposalLocations[index] = updated;
      notifyListeners();
    }
  }

  void toggleDisposalLocationStatus(String locationId) {
    final index = _disposalLocations.indexWhere((l) => l.id == locationId);
    if (index != -1) {
      final current = _disposalLocations[index];
      _disposalLocations[index] =
          current.copyWith(isOperational: !current.isOperational);
      notifyListeners();
    }
  }

  void setDisposalLoginEnabled(String locationId, bool enabled) {
    final index =
        _disposalLocations.indexWhere((location) => location.id == locationId);
    if (index == -1) return;
    _disposalLocations[index] =
        _disposalLocations[index].copyWith(loginEnabled: enabled);
    notifyListeners();
  }

  void requestDisposalPasswordReset(String locationId) {
    final index =
        _disposalLocations.indexWhere((location) => location.id == locationId);
    if (index == -1) return;
    _disposalLocations[index] =
        _disposalLocations[index].copyWith(passwordResetRequired: true);
    notifyListeners();
  }

  // Trip Assignment & Lifecycle
  String? validateTripAssignment({
    required String vehicleId,
    required String driverId,
    required String disposalLocationId,
  }) {
    final vehicle = _vehicles.firstWhere((v) => v.id == vehicleId);
    if (!vehicle.isAvailableForTrip) {
      return 'Vehicle ${vehicle.registrationNumber} is currently "${vehicle.status.label}" and cannot be assigned.';
    }
    final driver = _drivers.firstWhere((d) => d.id == driverId);
    if (!driver.isActiveForAssignment) {
      return 'Driver ${driver.name} is "${driver.employmentStatus.label}" and cannot be assigned.';
    }
    final disposal =
        _disposalLocations.firstWhere((l) => l.id == disposalLocationId);
    if (!disposal.isOperational) {
      return 'Disposal point "${disposal.name}" is currently inactive.';
    }
    return null;
  }

  void createTripAssignment(TripModel trip) {
    _trips.insert(0, trip);
    final vIdx = _vehicles.indexWhere((v) => v.id == trip.vehicleId);
    if (vIdx != -1 && _vehicles[vIdx].status == VehicleStatus.available) {
      _vehicles[vIdx] = _vehicles[vIdx].copyWith(status: VehicleStatus.assigned);
    }
    notifyListeners();
  }

  void updateTripAssignment(TripModel updated) {
    final index = _trips.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      _trips[index] = updated;
      notifyListeners();
    }
  }

  void cancelTripAssignment(String tripId) {
    final index = _trips.indexWhere((t) => t.id == tripId);
    if (index != -1) {
      final trip = _trips[index];
      _trips[index] = trip.copyWith(
        status: TripStatus.cancelled,
        progressPercent: 0,
      );
      final vIdx = _vehicles.indexWhere((v) => v.id == trip.vehicleId);
      if (vIdx != -1 && _vehicles[vIdx].status == VehicleStatus.assigned) {
        _vehicles[vIdx] =
            _vehicles[vIdx].copyWith(status: VehicleStatus.available);
      }
      notifyListeners();
    }
  }

  // Disposal Verification
  void verifyDisposal({
    required String tripId,
    required DisposalVerificationStatus status,
    required String remarks,
  }) {
    final index = _trips.indexWhere((t) => t.id == tripId);
    if (index != -1) {
      final current = _trips[index];
      _trips[index] = current.copyWith(
        verificationStatus: status,
        verificationRemarks: remarks,
        status: status == DisposalVerificationStatus.approved
            ? TripStatus.completed
            : current.status,
        completedAt: status == DisposalVerificationStatus.approved
            ? (current.completedAt ?? DateTime.now())
            : current.completedAt,
        progressPercent: status == DisposalVerificationStatus.approved
            ? 100
            : current.progressPercent,
      );
      notifyListeners();
    }
  }

  // Alerts
  void resolveAlert({
    required String alertId,
    required String remarks,
  }) {
    final index = _alerts.indexWhere((a) => a.id == alertId);
    if (index != -1) {
      _alerts[index] = _alerts[index].copyWith(
        isResolved: true,
        resolutionRemarks: remarks,
        resolvedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  // Settings
  void updateSettings({
    required String panchayatName,
    required String panchayatCode,
    required String district,
    required String adminName,
    required String adminEmail,
    required String adminPhone,
    required bool notifyCriticalAlerts,
    required bool notifyDisposalPending,
    required bool notifyMaintenanceReminders,
    required bool notifyDailyDigest,
  }) {
    _panchayatName = panchayatName;
    _panchayatCode = panchayatCode;
    _district = district;
    _adminName = adminName;
    _adminEmail = adminEmail;
    _adminPhone = adminPhone;
    _notifyCriticalAlerts = notifyCriticalAlerts;
    _notifyDisposalPending = notifyDisposalPending;
    _notifyMaintenanceReminders = notifyMaintenanceReminders;
    _notifyDailyDigest = notifyDailyDigest;
    notifyListeners();
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}
