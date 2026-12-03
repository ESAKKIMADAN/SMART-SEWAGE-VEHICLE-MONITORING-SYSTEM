import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'services/admin_backend_repository.dart';
import 'services/panchayat_admin_store.dart';
import 'services/supabase_admin_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final config = PanchayatAdminStore.loadSavedBackendConfig(prefs);

  AdminBackendRepository repo;
  if (config.hasSupabaseCredentials) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
    );
    repo = SupabaseAdminRepository(Supabase.instance.client);
  } else {
    repo = DemoPanchayatRepository();
  }

  final store = PanchayatAdminStore(
    repository: repo,
    prefs: prefs,
    config: config,
  );

  runApp(PanchayatAdminApp(store: store));
}
