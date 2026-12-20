import 'dart:typed_data';

import '../models/fstp_model.dart';
import '../models/payment_model.dart';
import '../models/visit_model.dart';

/// A problem the security guard should read (wrong password, blocked, ...).
class FstpException implements Exception {
  const FstpException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The server could not be reached. The store queues the arrival offline and
/// syncs it later with the same Visit ID (so there are no duplicates).
class NetworkFstpException extends FstpException {
  const NetworkFstpException([super.message = 'No network connection.']);
}

/// Everything the FSTP app needs from the shared system.
///
/// Two implementations:
///  * [LocalFstpRepository]    - DEMO mode, labelled test data in the browser.
///  * [SupabaseFstpRepository] - LIVE mode, the shared Supabase database.
///
/// No page or store talks to a database directly - only to this interface.
abstract class FstpRepository {
  /// true = clearly-labelled demo data, not government data.
  bool get isDemo;

  // ------------------------------------------------------------- session
  Future<FstpSession?> restoreSession();
  Future<FstpSession> signIn(String loginId, String password);
  Future<void> signOut();

  /// Fresh copy of the site, including the Admin-set tariff.
  Future<FstpSite> fetchSite(String siteId);

  // ------------------------------------------------------------- lookups
  /// Registered vehicle for a plate in any format, or null if unregistered.
  Future<RegisteredVehicle?> findVehicle(String plate);

  /// The Driver app's active trip for this vehicle heading to this FSTP.
  Future<OpenTrip?> findOpenTrip({
    required String siteId,
    required String plate,
  });

  /// An open (not finished / cancelled) visit for this vehicle, if any.
  Future<Visit?> findOpenVisit(String plate);

  // -------------------------------------------------------------- visits
  /// Saves a visit. Idempotent on [Visit.id] - saving the same visit twice
  /// never creates two records. [photo] is uploaded and linked when given.
  Future<Visit> saveVisit(Visit visit, {Uint8List? photo});
  Future<Visit?> getVisit(String id);
  Future<List<Visit>> listVisits(
    String siteId, {
    DateTime? since,
    int limit = 300,
  });
  Future<Uint8List?> loadPhoto(Visit visit);

  // ------------------------------------------------------------ payments
  Future<List<PaymentOrder>> listOrdersForVisit(String visitId);
  Future<PaymentOrder?> getOrder(String orderId);
  Future<PaymentOrder> saveOrder(PaymentOrder order);

  /// Applies a payment result to the visit, the order, the Admin payment
  /// ledger and - on success - closes the driver's trip. Idempotent: applying
  /// the same success twice does not create a second payment.
  Future<Visit> recordPaymentResult({
    required Visit visit,
    required PaymentOrder order,
    required PaymentStatus status,
  });

  // ---------------------------------------------------------------- logs
  /// Append-only. There is intentionally no update or delete.
  Future<void> appendLog(VisitLog log);
  Future<List<VisitLog>> listLogs(
    String siteId, {
    String? visitId,
    int limit = 200,
  });
}
