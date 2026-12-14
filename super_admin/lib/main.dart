import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'services/demo_repository.dart';
import 'services/repository.dart';
import 'services/supabase_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final saved = AppConfig.loadSaved(prefs);

  final SuperAdminRepository repo;
  if (saved.url.trim().isNotEmpty && saved.anonKey.trim().isNotEmpty) {
    await Supabase.initialize(
      url: saved.url.trim(),
      publishableKey: saved.anonKey.trim(),
    );
    repo = SupabaseRepository();
  } else {
    repo = DemoRepository();
  }

  runApp(SuperAdminApp(repo: repo, prefs: prefs));
}
