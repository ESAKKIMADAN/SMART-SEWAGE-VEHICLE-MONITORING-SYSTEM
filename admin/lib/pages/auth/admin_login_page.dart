import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/panchayat_admin_store.dart';

/// Panchayat Admin Sign-In screen with Demo mode + live Supabase Server Settings.
class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key, required this.store});

  final PanchayatAdminStore store;

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final TextEditingController _urlCtrl;
  late final TextEditingController _anonKeyCtrl;
  bool _useSupabase = false;
  bool _showServerSettings = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.store.config.supabaseUrl);
    _anonKeyCtrl = TextEditingController(
      text: widget.store.config.supabaseAnonKey,
    );
    _useSupabase = widget.store.isRemote;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _urlCtrl.dispose();
    _anonKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await widget.store.signIn(
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    );
  }

  Future<void> _applySettings() async {
    final ok = await widget.store.configureBackend(
      supabaseUrl: _urlCtrl.text,
      supabaseAnonKey: _anonKeyCtrl.text,
      useSupabase: _useSupabase,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Backend mode set to ${widget.store.repository.backendLabel}'
              : (widget.store.errorMessage ?? 'Could not save settings.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final demo = !store.isRemote;

    return Scaffold(
      backgroundColor: AppTheme.surfaceBg,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/tn_logo.png',
              package: 'panchayat_admin',
              height: 28,
              width: 28,
              errorBuilder: (_, _, _) => const Icon(
                Icons.account_balance_outlined,
                color: AppTheme.logoGreen,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                AppConstants.appName,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppTheme.cardBorder),
              ),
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
                          package: 'panchayat_admin',
                          height: 44,
                          width: 44,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 40,
                            color: AppTheme.logoGreen,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      AppConstants.appName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.blackText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      AppConstants.portalSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.logoGreen,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (demo)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.lightGreenCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.lightGreenBorder),
                        ),
                        child: const Text(
                          'Demo mode: aligned Chengalpattu sample data (TN-19-SV-1042). Connect Supabase below for live Vehicle & Super Admin sync.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.blackText,
                          ),
                        ),
                      )
                    else ...[
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Panchayat Admin Email',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (store.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        store.errorMessage!,
                        style: const TextStyle(color: AppTheme.criticalRed),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: store.isBusy ? null : _submit,
                        child: store.isBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(demo ? 'Enter Demo Portal' : 'Sign In'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => setState(
                          () => _showServerSettings = !_showServerSettings,
                        ),
                        icon: const Icon(Icons.settings, size: 17),
                        label: const Text('Supabase Connection'),
                      ),
                    ),
                    if (_showServerSettings) ...[
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Use Live Supabase Server'),
                        value: _useSupabase,
                        onChanged: (v) => setState(() => _useSupabase = v),
                      ),
                      TextField(
                        controller: _urlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Supabase URL',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _anonKeyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Supabase Anon Key',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: store.isBusy ? null : _applySettings,
                        child: const Text('Apply Connection'),
                      ),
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
