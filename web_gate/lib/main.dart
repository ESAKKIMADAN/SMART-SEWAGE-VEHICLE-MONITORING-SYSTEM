import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'services/web_gate_controller.dart';
import 'web_gate_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = WebGateController(prefs: prefs);

  if (controller.isRemote) {
    try {
      await Supabase.initialize(
        url: controller.supabaseUrl,
        publishableKey: controller.supabaseAnonKey,
      );
    } catch (_) {
      // Allow booting cleanly into Gate setup / Demo fallback
    }
  }

  runApp(WebGateApp(controller: controller));
}
