import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'services/driver_backend_repository.dart';
import 'services/driver_store.dart';
import 'services/local_driver_repository.dart';
import 'services/supabase_driver_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final config = DriverStore.loadSavedBackendConfig(prefs);

  DriverBackendRepository repository;
  if (config.hasSupabaseCredentials) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
    );
    repository = SupabaseDriverRepository(Supabase.instance.client);
  } else {
    repository = LocalDriverRepository(prefs);
  }

  final store = DriverStore(
    prefs: prefs,
    repository: repository,
    config: config,
  );

  runApp(DriverApp(store: store));
}
