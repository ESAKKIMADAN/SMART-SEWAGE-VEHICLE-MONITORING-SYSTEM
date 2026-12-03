import '../models/models.dart';

/// All data access for the Super Admin site goes through this interface.
/// Two implementations: [SupabaseRepository] (live) and [DemoRepository] (sample data).
abstract class SuperAdminRepository {
  bool get isDemo;

  /// Returns null on success, otherwise a message safe to show to the user.
  Future<String?> signIn(String email, String password);
  Future<void> signOut();

  /// Name of the signed-in user (for the top bar).
  String get userLabel;

  Future<List<Panchayat>> panchayats();
  Future<void> createPanchayat(Panchayat p);
  Future<void> updatePanchayat(Panchayat p);

  /// Panchayat Admin accounts (provisioned strictly by the single Super Admin).
  Future<List<PanchayatAdminAccount>> panchayatAdmins();
  Future<void> provisionPanchayatAdmin({
    required String panchayatId,
    required String loginId,
    required String email,
    required String password,
    required String fullName,
  });

  Future<List<Vehicle>> vehicles();
  Future<List<Trip>> trips();
  Future<List<AlertItem>> alerts();
  Future<void> resolveAlert(String id, String remarks);

  /// Time-limited link for a private disposal photo, or null if unavailable.
  Future<String?> photoUrl(String storagePath);

  /// Calls [onChange] when vehicles/alerts/trips change. Returns a disposer.
  void Function() listenForChanges(void Function() onChange);
}
