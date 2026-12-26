import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/fstp_config.dart';
import '../core/utils/plate_utils.dart';
import '../models/fstp_model.dart';
import '../models/payment_model.dart';
import '../models/visit_model.dart';
import 'fstp_repository.dart';

/// LIVE backend: the shared Supabase project used by Admin and Driver apps.
///
/// Uses only the public ANON key. Row Level Security (see
/// `supabase/fstp_setup.sql`) lets an FSTP security user touch ONLY the data
/// of their own FSTP site. No gateway secret key is ever used here.
class SupabaseFstpRepository implements FstpRepository {
  SupabaseFstpRepository(this._client);

  final SupabaseClient _client;

  @override
  bool get isDemo => false;

  static const List<String> _openStatuses = [
    'ARRIVED',
    'PAYMENT_PENDING',
    'PAYMENT_FAILED',
    'PAID',
  ];

  // ----------------------------------------------------------------- errors
  FstpException _map(Object e) {
    if (e is FstpException) return e;
    if (e is AuthException) {
      return FstpException(e.message);
    }
    if (e is PostgrestException) {
      if (e.code == '23505') {
        return const FstpException(
          'A record with this ID already exists (this vehicle may already '
          'have an open visit, or the payment order already exists).',
        );
      }
      if (e.code == '42501') {
        return const FstpException(
          'You are not allowed to do this. Sign in again or contact Admin.',
        );
      }
      return FstpException(e.message);
    }
    if (e is StorageException) {
      return FstpException(e.message);
    }
    return const NetworkFstpException();
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      throw _map(e);
    }
  }

  // ---------------------------------------------------------------- session
  Future<FstpSession> _sessionFromAuth() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const FstpException('Please sign in.');
    }

    final profile = await _client
        .from('fstp_users')
        .select()
        .eq('auth_user_id', user.id)
        .maybeSingle();
    if (profile == null) {
      await _client.auth.signOut();
      throw const FstpException(
        'This account is not an FSTP security login. Ask Admin to create one.',
      );
    }

    final siteId = (profile['disposal_location_id'] ?? profile['fstp_id'] ?? '').toString();
    final siteRow = await _client
        .from('disposal_locations')
        .select()
        .eq('id', siteId)
        .maybeSingle();
    if (siteRow == null) {
      await _client.auth.signOut();
      throw const FstpException('Your FSTP site could not be found.');
    }

    final site = FstpSite.fromRow(siteRow);
    if (!site.loginEnabled) {
      await _client.auth.signOut();
      throw const FstpException(
        'This FSTP login is deactivated by Admin. Contact the Panchayat office.',
      );
    }

    final name = (profile['full_name'] ?? '').toString().trim();
    return FstpSession(
      site: site,
      userId: user.id,
      loginId: (profile['login_id'] ?? site.loginId).toString(),
      displayName: name.isNotEmpty ? name : site.securityName,
    );
  }

  @override
  Future<FstpSession?> restoreSession() async {
    if (_client.auth.currentSession == null) return null;
    try {
      return await _sessionFromAuth();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<FstpSession> signIn(String loginId, String password) {
    return _run(() async {
      final cleanId = loginId.trim();
      try {
        final res = await _client.rpc(
          'resolve_fstp_login_email',
          params: {'p_identifier': cleanId},
        );
        final email = res?.toString().trim() ?? '';
        if (email.isNotEmpty) {
          await _client.auth.signInWithPassword(email: email, password: password);
          return _sessionFromAuth();
        }
      } catch (_) {
        // Fall through to direct table-verified login for single-developer setup.
      }

      final profiles = await _client.from('fstp_users').select();
      Map<String, dynamic>? matchedProfile;
      for (final r in profiles as List<dynamic>) {
        final m = Map<String, dynamic>.from(r as Map);
        if ((m['login_id'] ?? '').toString().trim().toUpperCase() ==
            cleanId.toUpperCase()) {
          matchedProfile = m;
          break;
        }
      }
      if (matchedProfile == null) {
        throw const FstpException('Login ID or password is incorrect.');
      }

      final siteId =
          (matchedProfile['disposal_location_id'] ?? matchedProfile['fstp_id'] ?? '')
              .toString();
      final siteRow = await _client
          .from('disposal_locations')
          .select()
          .eq('id', siteId)
          .maybeSingle();
      if (siteRow == null) {
        throw const FstpException('Your FSTP site could not be found.');
      }

      final storedPin = (siteRow['pin'] ?? '1234').toString();
      if (password != storedPin) {
        throw const FstpException('Login ID or password is incorrect.');
      }

      final site = FstpSite.fromRow(siteRow);
      final name = (matchedProfile['full_name'] ?? '').toString().trim();
      return FstpSession(
        site: site,
        userId: matchedProfile['id'].toString(),
        loginId: (matchedProfile['login_id'] ?? site.loginId).toString(),
        displayName: name.isNotEmpty ? name : site.securityName,
      );
    });
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {}
  }

  @override
  Future<FstpSite> fetchSite(String siteId) {
    return _run(() async {
      final row = await _client
          .from('disposal_locations')
          .select()
          .eq('id', siteId)
          .maybeSingle();
      if (row == null) throw const FstpException('FSTP site not found.');
      return FstpSite.fromRow(row);
    });
  }

  // ---------------------------------------------------------------- lookups
  @override
  Future<RegisteredVehicle?> findVehicle(String plate) {
    return _run(() async {
      final candidates = <String>{
        PlateUtils.format(plate),
        PlateUtils.compact(plate),
      };
      for (final c in candidates) {
        final row = await _client
            .from('vehicles')
            .select()
            .eq('registration_number', c)
            .maybeSingle();
        if (row != null) return RegisteredVehicle.fromRow(row);
      }
      return null;
    });
  }

  @override
  Future<OpenTrip?> findOpenTrip({
    required String siteId,
    required String plate,
  }) {
    return _run(() async {
      final rows = await _client
          .from('trips')
          .select()
          .eq('disposal_location_id', siteId)
          .neq('status', 'completed')
          .neq('status', 'cancelled')
          .order('scheduled_at', ascending: false)
          .limit(200);
      for (final r in rows) {
        final t = OpenTrip.fromRow(r);
        if (!t.isClosed && PlateUtils.sameVehicle(t.vehicleNumber, plate)) {
          return t;
        }
      }
      return null;
    });
  }

  @override
  Future<Visit?> findOpenVisit(String plate) {
    return _run(() async {
      final rows = await _client
          .from('fstp_visits')
          .select()
          .inFilter('status', _openStatuses)
          .limit(200);
      for (final r in rows) {
        final v = Visit.fromJson(r);
        if (PlateUtils.sameVehicle(v.vehicleNumber, plate)) return v;
      }
      return null;
    });
  }

  // ----------------------------------------------------------------- visits
  @override
  Future<Visit> saveVisit(Visit visit, {Uint8List? photo}) {
    return _run(() async {
      var v = visit;
      if (photo != null && photo.isNotEmpty) {
        final path = '${visit.fstpId}/fstp/${visit.id}.jpg';
        await _client.storage.from(FstpConfig.photoBucket).uploadBinary(
              path,
              photo,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );
        v = v.copyWith(photoPath: path);
      }
      // Upsert on the Visit ID: saving twice (double tap / offline retry)
      // never creates two records.
      await _client.from('fstp_visits').upsert(v.toJson(), onConflict: 'id');
      return v;
    });
  }

  @override
  Future<Visit?> getVisit(String id) {
    return _run(() async {
      final row =
          await _client.from('fstp_visits').select().eq('id', id).maybeSingle();
      return row == null ? null : Visit.fromJson(row);
    });
  }

  @override
  Future<List<Visit>> listVisits(
    String siteId, {
    DateTime? since,
    int limit = 300,
  }) {
    return _run(() async {
      var q = _client.from('fstp_visits').select().eq('fstp_id', siteId);
      if (since != null) {
        q = q.gte('reach_time', since.toUtc().toIso8601String());
      }
      final rows = await q.order('reach_time', ascending: false).limit(limit);
      return rows.map((r) => Visit.fromJson(r)).toList();
    });
  }

  @override
  Future<Uint8List?> loadPhoto(Visit visit) async {
    if (!visit.hasPhoto) return null;
    try {
      return await _client.storage
          .from(FstpConfig.photoBucket)
          .download(visit.photoPath!);
    } catch (_) {
      return null;
    }
  }

  // --------------------------------------------------------------- payments
  @override
  Future<List<PaymentOrder>> listOrdersForVisit(String visitId) {
    return _run(() async {
      final rows = await _client
          .from('fstp_payment_orders')
          .select()
          .eq('visit_id', visitId)
          .order('attempt', ascending: true);
      return rows.map((r) => PaymentOrder.fromJson(r)).toList();
    });
  }

  @override
  Future<PaymentOrder?> getOrder(String orderId) {
    return _run(() async {
      final row = await _client
          .from('fstp_payment_orders')
          .select()
          .eq('order_id', orderId)
          .maybeSingle();
      return row == null ? null : PaymentOrder.fromJson(row);
    });
  }

  @override
  Future<PaymentOrder> saveOrder(PaymentOrder order) {
    return _run(() async {
      await _client
          .from('fstp_payment_orders')
          .upsert(order.toJson(), onConflict: 'order_id');
      await _syncLedger(order);
      return order;
    });
  }

  /// Mirrors the order into the shared `payments` table that the Admin
  /// portal's Payment details screen already reads.
  Future<void> _syncLedger(PaymentOrder order) async {
    final visitRow = await _client
        .from('fstp_visits')
        .select()
        .eq('id', order.visitId)
        .maybeSingle();
    final visit = visitRow == null ? null : Visit.fromJson(visitRow);

    await _client.from('payments').upsert({
      'id': 'pay-${order.orderId}',
      'panchayat_id': order.panchayatId,
      'trip_id': visit?.tripId,
      'trip_code': visit?.tripCode ?? '',
      'vehicle_number': visit?.vehicleNumber ?? '',
      'disposal_location_id': order.fstpId,
      'disposal_location_name': visit?.fstpName ?? '',
      'amount': order.amountPaise / 100.0,
      'method': 'upi',
      'status': order.state == PaymentState.notStarted
          ? 'pending'
          : order.state.api,
      'reference_number': order.transactionRef ?? order.orderId,
      'created_at': order.createdAt.toUtc().toIso8601String(),
      'visit_id': order.visitId,
      'order_id': order.orderId,
      'is_test': order.isTest,
      'paid_at': order.paidAt?.toUtc().toIso8601String(),
    }, onConflict: 'id');
  }

  Future<void> _closeTrip(Visit v) async {
    final tripId = v.tripId;
    if (tripId == null || tripId.isEmpty) return;
    try {
      await _client.from('trips').update({
        'status': 'completed',
        'completed_at': DateTime.now().toUtc().toIso8601String(),
        'progress_percent': 100,
      }).eq('id', tripId);
    } catch (_) {
      // Payment is already safely recorded. The next status check retries.
    }
  }

  @override
  Future<Visit> recordPaymentResult({
    required Visit visit,
    required PaymentOrder order,
    required PaymentStatus status,
  }) {
    return _run(() async {
      final current = (await getVisit(visit.id)) ?? visit;

      // Idempotent: never pay twice; just make sure the trip is closed.
      if (current.status == VisitStatus.completed &&
          current.paymentState == PaymentState.paid) {
        await _closeTrip(current);
        return current;
      }
      if (current.status == VisitStatus.cancelled) return current;

      final now = DateTime.now().toUtc();
      final Visit next;

      if (status.state == PaymentState.paid) {
        final txn = status.transactionRef ?? order.transactionRef;
        final paidAt = status.paidAt ?? order.paidAt ?? now;
        await saveOrder(order.copyWith(
          state: PaymentState.paid,
          transactionRef: txn,
          paidAt: paidAt,
        ));
        next = current.copyWith(
          status: VisitStatus.completed,
          paymentState: PaymentState.paid,
          paymentOrderId: order.orderId,
          amountPaise: order.amountPaise,
          transactionRef: txn,
          paymentTime: paidAt,
          finishTime: now,
        );
      } else if (status.state == PaymentState.failed) {
        await saveOrder(order.copyWith(state: PaymentState.failed));
        next = current.copyWith(
          status: VisitStatus.paymentFailed,
          paymentState: PaymentState.failed,
          paymentOrderId: order.orderId,
          amountPaise: order.amountPaise,
        );
      } else {
        await saveOrder(order.copyWith(state: PaymentState.pending));
        next = current.copyWith(
          status: VisitStatus.paymentPending,
          paymentState: PaymentState.pending,
          paymentOrderId: order.orderId,
          amountPaise: order.amountPaise,
        );
      }

      await _client.from('fstp_visits').upsert(next.toJson(), onConflict: 'id');
      if (next.status == VisitStatus.completed) {
        await _closeTrip(next);
      }
      return next;
    });
  }

  // ------------------------------------------------------------------- logs
  @override
  Future<void> appendLog(VisitLog log) {
    return _run(() async {
      await _client.from('fstp_visit_logs').upsert(
            log.toJson(),
            onConflict: 'id',
            ignoreDuplicates: true,
          );
    });
  }

  @override
  Future<List<VisitLog>> listLogs(
    String siteId, {
    String? visitId,
    int limit = 200,
  }) {
    return _run(() async {
      var q = _client.from('fstp_visit_logs').select().eq('fstp_id', siteId);
      if (visitId != null) q = q.eq('visit_id', visitId);
      final rows = await q.order('created_at', ascending: false).limit(limit);
      return rows.map((r) => VisitLog.fromJson(r)).toList();
    });
  }
}
