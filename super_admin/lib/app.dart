import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'pages/auth/login_page.dart';
import 'services/demo_repository.dart';
import 'services/repository.dart';
import 'services/store.dart';
import 'services/supabase_repository.dart';
import 'widgets/shell.dart';

class SuperAdminApp extends StatefulWidget {
  const SuperAdminApp({super.key, required this.repo, this.prefs});
  final SuperAdminRepository repo;
  final SharedPreferences? prefs;

  @override
  State<SuperAdminApp> createState() => _SuperAdminAppState();
}

class _SuperAdminAppState extends State<SuperAdminApp> {
  late SuperAdminRepository _repo = widget.repo;
  late SuperAdminStore _store = SuperAdminStore(_repo);
  bool _signedIn = false;

  void _onSignedIn() {
    setState(() => _signedIn = true);
    _store.start();
  }

  Future<void> _switchBackend({
    required String url,
    required String anonKey,
    required bool useSupabase,
  }) async {
    final prefs = widget.prefs ?? await SharedPreferences.getInstance();
    await AppConfig.saveCredentials(
      prefs,
      url: useSupabase ? url : '',
      anonKey: useSupabase ? anonKey : '',
    );

    final SuperAdminRepository nextRepo;
    if (useSupabase && url.trim().isNotEmpty && anonKey.trim().isNotEmpty) {
      try {
        await Supabase.initialize(
          url: url.trim(),
          publishableKey: anonKey.trim(),
        );
      } catch (_) {
        // Already initialized in this isolate
      }
      nextRepo = SupabaseRepository();
    } else {
      nextRepo = DemoRepository();
    }

    final old = _store;
    old.stop();
    setState(() {
      _repo = nextRepo;
      _store = SuperAdminStore(_repo);
      _signedIn = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  Future<void> _onSignOut() async {
    final old = _store;
    old.stop();
    await _repo.signOut();
    if (!mounted) return;
    setState(() {
      _store = SuperAdminStore(_repo);
      _signedIn = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SSVMS Super Admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: _signedIn
            ? AppShell(store: _store, onSignOut: _onSignOut)
            : LoginPage(
                repo: _repo,
                prefs: widget.prefs,
                onSignedIn: _onSignedIn,
                onApplyBackend: _switchBackend,
              ),
      );
}
