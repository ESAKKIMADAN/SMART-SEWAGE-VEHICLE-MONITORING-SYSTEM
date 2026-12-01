import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'services/demo_repository.dart';
import 'services/repository.dart';
import 'services/supabase_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SuperAdminRepository repo;
  if (AppConfig.hasSupabase) {
    await Supabase.initialize(url: AppConfig.supabaseUrl, publishableKey: AppConfig.supabaseAnonKey);
    repo = SupabaseRepository();
  } else {
    repo = DemoRepository();
  }

  runApp(SuperAdminApp(repo: repo));
}
