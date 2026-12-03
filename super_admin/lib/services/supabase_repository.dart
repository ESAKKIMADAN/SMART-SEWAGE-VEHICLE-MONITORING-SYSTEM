import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../models/models.dart';
import 'repository.dart';

class SupabaseRepository implements SuperAdminRepository {
  SupabaseRepository({String initialLabel = ''}) : _label = initialLabel;

  SupabaseClient get _db => Supabase.instance.client;

  String _label;

  void setUserLabel(String label) => _label = label;

  @override
  bool get isDemo => false;

  @override
  String get userLabel => _label.isNotEmpty ? _label : (_db.auth.currentUser?.email ?? '');

  @override
  Future<String?> signIn(String email, String password) async {
    try {
      final res = await _db.auth.signInWithPassword(email: email.trim(), password: password);
      final uid = res.user?.id;
      if (uid == null) return 'Sign-in failed. Please try again.';

      // Only Super Admins may use this website.
      final profile = await _db
          .from('app_profiles')
          .select('role, full_name')
          .eq('auth_user_id', uid)
          .maybeSingle();
      if (profile == null || profile['role'] != 'super_admin') {
        await _db.auth.signOut();
        return 'This account is not a Super Admin account.';
      }
      _label = (profile['full_name'] ?? '') as String;
      return null;
    } on AuthException catch (e) {
      return e.message;
    } on PostgrestException {
      await _db.auth.signOut();
      return 'Setup incomplete: run super_admin_policies.sql and add your app_profiles row.';
    } catch (_) {
      return 'Could not reach the server. Check your internet connection.';
    }
  }

  @override
  Future<void> signOut() => _db.auth.signOut();

  List<Map<String, dynamic>> _rows(dynamic data) => (data as List).cast<Map<String, dynamic>>();

  @override
  Future<List<Panchayat>> panchayats() async {
    final data = await _db.from('panchayats').select().order('name');
    return _rows(data).map(Panchayat.fromMap).toList();
  }

  @override
  Future<void> createPanchayat(Panchayat p) async {
    await _db.from('panchayats').insert(p.toMap());
  }

  @override
  Future<void> updatePanchayat(Panchayat p) async {
    final map = p.toMap()..remove('id');
    await _db.from('panchayats').update(map).eq('id', p.id);
  }

  @override
  Future<List<Vehicle>> vehicles() async {
    final data = await _db.from('vehicles').select().order('registration_number');
    return _rows(data).map(Vehicle.fromMap).toList();
  }

  @override
  Future<List<Trip>> trips() async {
    final data = await _db.from('trips').select().order('scheduled_at', ascending: false).limit(1000);
    return _rows(data).map(Trip.fromMap).toList();
  }

  @override
  Future<List<AlertItem>> alerts() async {
    final data = await _db.from('alerts').select().order('created_at', ascending: false).limit(1000);
    return _rows(data).map(AlertItem.fromMap).toList();
  }

  @override
  Future<void> resolveAlert(String id, String remarks) async {
    await _db.from('alerts').update({
      'is_resolved': true,
      'resolution_remarks': remarks,
      'resolved_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id);
  }

  @override
  Future<String?> photoUrl(String storagePath) async {
    if (storagePath.isEmpty ||
        storagePath.startsWith('live-scanner://') ||
        storagePath.startsWith('offline-pending://')) {
      return null;
    }
    try {
      return await _db.storage.from(AppConfig.photoBucket).createSignedUrl(storagePath, 300);
    } catch (_) {
      return null;
    }
  }

  @override
  void Function() listenForChanges(void Function() onChange) {
    final channel = _db.channel('super-admin-live');
    for (final table in const ['panchayats', 'vehicles', 'alerts', 'trips', 'drivers']) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => onChange(),
      );
    }
    channel.subscribe();
    return () => _db.removeChannel(channel);
  }
}
