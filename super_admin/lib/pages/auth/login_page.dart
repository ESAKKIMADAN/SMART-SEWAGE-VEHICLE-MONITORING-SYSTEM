import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../services/repository.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.repo,
    this.prefs,
    required this.onSignedIn,
    this.onApplyBackend,
  });

  final SuperAdminRepository repo;
  final SharedPreferences? prefs;
  final VoidCallback onSignedIn;
  final Future<void> Function({
    required String url,
    required String anonKey,
    required bool useSupabase,
  })? onApplyBackend;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final TextEditingController _urlCtrl;
  late final TextEditingController _keyCtrl;
  bool _busy = false;
  bool _hide = true;
  bool _showConnection = false;
  bool _useSupabase = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final saved = widget.prefs != null
        ? AppConfig.loadSaved(widget.prefs!)
        : (url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
    _urlCtrl = TextEditingController(text: saved.url);
    _keyCtrl = TextEditingController(text: saved.anonKey);
    _useSupabase = !widget.repo.isDemo;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!widget.repo.isDemo && (_email.text.trim().isEmpty || _password.text.isEmpty)) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.repo.signIn(_email.text, _password.text);
    if (!mounted) return;
    if (err == null) {
      widget.onSignedIn();
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = widget.repo.isDemo;
    return Scaffold(
      backgroundColor: AppTheme.surfaceBg,
      appBar: AppBar(
        title: Row(children: [
          Image.asset(
            'assets/images/tn_logo.png',
            package: 'super_admin',
            height: 28,
            width: 28,
            errorBuilder: (_, _, _) => const Icon(
              Icons.account_balance_outlined,
              color: AppTheme.logoGreen,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(AppConfig.appName,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.lightGreenCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.lightGreenBorder),
                        ),
                        child: Image.asset(
                          'assets/images/tn_logo.png',
                          package: 'super_admin',
                          height: 44,
                          width: 44,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.local_shipping_outlined,
                            size: 40,
                            color: AppTheme.logoGreen,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      AppConfig.appName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.blackText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      AppConfig.portal,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.logoGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (demo)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.lightGreenCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.lightGreenBorder),
                        ),
                        child: const Text(
                          'Demo mode: showing Chengalpattu District sample data. Connect Supabase below for live sync.',
                          style: TextStyle(color: AppTheme.blackText, fontSize: 13),
                        ),
                      )
                    else ...[
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(labelText: 'Email'),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _password,
                        obscureText: _hide,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          suffixIcon: IconButton(
                            icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: AppTheme.red)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(demo ? 'Enter demo' : 'Sign in'),
                    ),
                    if (widget.onApplyBackend != null) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => setState(
                              () => _showConnection = !_showConnection),
                          icon: const Icon(Icons.settings, size: 17),
                          label: const Text('Supabase Connection'),
                        ),
                      ),
                      if (_showConnection) ...[
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Use Live Supabase Server'),
                          value: _useSupabase,
                          onChanged: (v) => setState(() => _useSupabase = v),
                        ),
                        TextField(
                          controller: _urlCtrl,
                          decoration: const InputDecoration(labelText: 'Supabase URL'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _keyCtrl,
                          decoration: const InputDecoration(labelText: 'Supabase Anon Key'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () async {
                                  await widget.onApplyBackend!(
                                    url: _urlCtrl.text,
                                    anonKey: _keyCtrl.text,
                                    useSupabase: _useSupabase,
                                  );
                                },
                          child: const Text('Apply Connection'),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
