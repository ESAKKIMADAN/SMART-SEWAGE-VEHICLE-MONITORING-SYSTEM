import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'pages/auth/login_page.dart';
import 'services/repository.dart';
import 'services/store.dart';
import 'widgets/shell.dart';

class SuperAdminApp extends StatefulWidget {
  const SuperAdminApp({super.key, required this.repo});
  final SuperAdminRepository repo;

  @override
  State<SuperAdminApp> createState() => _SuperAdminAppState();
}

class _SuperAdminAppState extends State<SuperAdminApp> {
  late SuperAdminStore _store = SuperAdminStore(widget.repo);
  bool _signedIn = false;

  void _onSignedIn() {
    setState(() => _signedIn = true);
    _store.start();
  }

  Future<void> _onSignOut() async {
    final old = _store;
    old.stop();
    await widget.repo.signOut();
    if (!mounted) return;
    setState(() {
      _store = SuperAdminStore(widget.repo); // fresh store: no data left from the previous session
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
            : LoginPage(repo: widget.repo, onSignedIn: _onSignedIn),
      );
}
