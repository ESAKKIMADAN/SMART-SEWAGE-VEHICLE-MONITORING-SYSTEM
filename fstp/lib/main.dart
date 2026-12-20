import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/fstp_config.dart';
import 'services/fstp_repository.dart';
import 'services/fstp_store.dart';
import 'services/local_fstp_repository.dart';
import 'services/payment_gateway.dart';
import 'services/supabase_fstp_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  final FstpRepository repository;
  if (FstpConfig.hasSupabase) {
    await Supabase.initialize(
      url: FstpConfig.supabaseUrl,
      publishableKey: FstpConfig.supabaseAnonKey,
    );
    repository = SupabaseFstpRepository(Supabase.instance.client);
  } else {
    // No Supabase keys given: clearly-labelled DEMO mode with local test data.
    repository = LocalFstpRepository(prefs);
  }

  // The ONE place that decides which payment gateway is used.
  final PaymentGateway gateway =
      FstpConfig.testMode ? MockPaymentGateway(repository) : RealPaymentGateway();

  final store = FstpStore(
    prefs: prefs,
    repository: repository,
    gateway: gateway,
  );
  runApp(FstpApp(store: store));
  await store.init();
}
