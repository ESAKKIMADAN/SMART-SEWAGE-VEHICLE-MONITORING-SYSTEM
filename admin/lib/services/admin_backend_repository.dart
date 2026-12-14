import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/owner_model.dart';
import '../models/payment_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';

/// Complete Panchayat dataset fetched by Demo or Supabase backend.
class AdminBundle {
  const AdminBundle({
    required this.panchayatId,
    required this.panchayatName,
    required this.panchayatCode,
    required this.district,
    required this.adminName,
    required this.adminEmail,
    required this.adminPhone,
    required this.owners,
    required this.vehicles,
    required this.drivers,
    required this.disposalLocations,
    required this.trips,
    this.payments = const [],
    required this.alerts,
  });

  final String panchayatId;
  final String panchayatName;
  final String panchayatCode;
  final String district;
  final String adminName;
  final String adminEmail;
  final String adminPhone;
  final List<OwnerModel> owners;
  final List<VehicleModel> vehicles;
  final List<DriverModel> drivers;
  final List<DisposalLocationModel> disposalLocations;
  final List<TripModel> trips;
  final List<PaymentModel> payments;
  final List<AlertModel> alerts;
}

/// Repository contract shared between Demo mode and Supabase PostgreSQL + Realtime.
abstract class AdminBackendRepository {
  bool get isRemote;
  String get backendLabel;
  String get panchayatId;

  Future<String?> signIn({required String email, required String password});
  Future<void> signOut();

  Future<AdminBundle> loadBundle();

  Future<void> upsertOwner(OwnerModel owner);
  Future<void> upsertVehicle(VehicleModel vehicle);
  Future<void> deleteVehicle(String vehicleId);
  Future<void> upsertDriver(DriverModel driver);
  Future<void> upsertDisposalLocation(DisposalLocationModel location);
  Future<void> upsertTrip(TripModel trip);
  Future<void> updateAlert(AlertModel alert);
  Future<void> updatePanchayatInfo({
    required String panchayatId,
    required String name,
    required String code,
    required String district,
    required String contactName,
    required String contactPhone,
    required String contactEmail,
  });

  Future<String?> signedPhotoUrl(String storagePath);
  void Function() listenForChanges(void Function() onChange);
}
