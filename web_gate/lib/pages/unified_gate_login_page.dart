import 'package:flutter/material.dart';
import 'package:panchayat_admin/core/theme/app_theme.dart' as admin_theme;

import '../services/web_gate_controller.dart';

/// Unified Web Gate Sign-In page styled identically to the Vehicle App
/// (White + Very Light Green + Tamil Nadu Government Emblem + Google Sans).
class UnifiedGateLoginPage extends StatefulWidget {
  const UnifiedGateLoginPage({super.key, required this.controller});

  final WebGateController controller;

  @override
  State<UnifiedGateLoginPage> createState() => _UnifiedGateLoginPageState();
}

class _UnifiedGateLoginPageState extends State<UnifiedGateLoginPage> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final TextEditingController _urlCtrl;
  late final TextEditingController _anonKeyCtrl;

  GatePortalRole _selectedRole = GatePortalRole.panchayatAdmin;
  bool _obscurePassword = true;
  bool _showConnection = false;
  bool _useSupabaseSwitch = false;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.controller.supabaseUrl);
    _anonKeyCtrl = TextEditingController(
      text: widget.controller.supabaseAnonKey,
    );
    _useSupabaseSwitch = widget.controller.isRemote;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _urlCtrl.dispose();
    _anonKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitLive() async {
    await widget.controller.signInWithSupabase(
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
      preferredPortal: _selectedRole,
    );
  }

  Future<void> _applyConnection() async {
    final ok = await widget.controller.configureBackend(
      url: _urlCtrl.text,
      anonKey: _anonKeyCtrl.text,
      useSupabase: _useSupabaseSwitch,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (widget.controller.isRemote
                  ? 'Connected to Live Supabase backend.'
                  : 'Switched to Unified Demo Mode.')
              : (widget.controller.errorMessage ?? 'Could not save settings.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final demo = !ctrl.isRemote;

    return Scaffold(
      backgroundColor: admin_theme.AppTheme.surfaceBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: admin_theme.AppTheme.blackText,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: admin_theme.AppTheme.cardBorder),
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/images/tn_logo.png',
              height: 30,
              width: 30,
              errorBuilder: (_, _, _) => const Icon(
                Icons.account_balance_outlined,
                color: admin_theme.AppTheme.logoGreen,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Chengalpattu Smart Sewage Command Gate',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: admin_theme.AppTheme.blackText,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: admin_theme.AppTheme.lightGreenCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: admin_theme.AppTheme.lightGreenBorder,
                ),
              ),
              child: Text(
                demo ? 'Demo Gate' : 'Supabase Live',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: admin_theme.AppTheme.logoGreen,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(
                    color: admin_theme.AppTheme.cardBorder,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: admin_theme.AppTheme.lightGreenCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: admin_theme.AppTheme.lightGreenBorder,
                              ),
                            ),
                            child: Image.asset(
                              'assets/images/tn_logo.png',
                              height: 36,
                              width: 36,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.account_balance_outlined,
                                size: 30,
                                color: admin_theme.AppTheme.logoGreen,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SMART SEWAGE VEHICLE MONITORING SYSTEM',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: admin_theme.AppTheme.blackText,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Government of Tamil Nadu • Panchayat Admin & Collector Office Gate',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: admin_theme.AppTheme.subtleLabel,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Select Access Role',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: admin_theme.AppTheme.blackText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 500;
                          final cards = [
                            _RoleCard(
                              title: 'Panchayat Admin',
                              subtitle:
                                  'Fleet, Drivers, Dispatch Trips, Live GPS & ML Verification',
                              icon: Icons.admin_panel_settings_outlined,
                              selected: _selectedRole ==
                                  GatePortalRole.panchayatAdmin,
                              onTap: () => setState(
                                () => _selectedRole =
                                    GatePortalRole.panchayatAdmin,
                              ),
                            ),
                            _RoleCard(
                              title: 'Super Admin',
                              subtitle:
                                  'District Collector Office • All Panchayats, KPIs & Alerts',
                              icon: Icons.shield_outlined,
                              selected:
                                  _selectedRole == GatePortalRole.superAdmin,
                              onTap: () => setState(
                                () => _selectedRole = GatePortalRole.superAdmin,
                              ),
                            ),
                          ];
                          if (stacked) {
                            return Column(
                              children: [
                                cards[0],
                                const SizedBox(height: 10),
                                cards[1],
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: cards[0]),
                              const SizedBox(width: 12),
                              Expanded(child: cards[1]),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      if (demo) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: admin_theme.AppTheme.lightGreenCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: admin_theme.AppTheme.lightGreenBorder,
                            ),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Synced Chengalpattu Demo Data',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: admin_theme.AppTheme.blackText,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Synced with Vehicle App: Vehicle TN-19-SV-1042 • Driver Madan Kumar • Trip TRP-CGL-101 • Chengalpattu FSTP & STP Plant. Choose a role above to enter directly.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: admin_theme.AppTheme.blackText,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: ctrl.isBusy
                                ? null
                                : () {
                                    if (_selectedRole ==
                                        GatePortalRole.superAdmin) {
                                      ctrl.enterDemoAsSuperAdmin();
                                    } else {
                                      ctrl.enterDemoAsPanchayatAdmin();
                                    }
                                  },
                            icon: ctrl.isBusy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.login_rounded),
                            label: Text(
                              _selectedRole == GatePortalRole.superAdmin
                                  ? 'Enter Super Admin Portal (Demo)'
                                  : 'Enter Panchayat Admin Portal (Demo)',
                            ),
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.username],
                          decoration: const InputDecoration(
                            labelText: 'Officer Email',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => _submitLive(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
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
                        const SizedBox(height: 8),
                        const Text(
                          'Role (Panchayat Admin or Super Admin) is automatically routed from your Supabase app_profiles record.',
                          style: TextStyle(
                            fontSize: 12,
                            color: admin_theme.AppTheme.subtleLabel,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: ctrl.isBusy ? null : _submitLive,
                            icon: ctrl.isBusy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.login_rounded),
                            label: const Text('Sign In to Web Portal'),
                          ),
                        ),
                      ],
                      if (ctrl.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: admin_theme.AppTheme.criticalRedBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            ctrl.errorMessage!,
                            style: const TextStyle(
                              color: admin_theme.AppTheme.criticalRed,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => setState(
                            () => _showConnection = !_showConnection,
                          ),
                          icon: const Icon(Icons.settings, size: 17),
                          label: const Text('Supabase Connection'),
                        ),
                      ),
                      if (_showConnection) ...[
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Use Live Supabase Server'),
                          subtitle: const Text(
                            'Connect both Panchayat Admin & Super Admin to live database',
                          ),
                          value: _useSupabaseSwitch,
                          onChanged: (v) =>
                              setState(() => _useSupabaseSwitch = v),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _urlCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Supabase URL',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _anonKeyCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Supabase Anon / Publishable Key',
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: ctrl.isBusy ? null : _applyConnection,
                          child: const Text('Save & Apply Connection'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? admin_theme.AppTheme.lightGreenCard
              : admin_theme.AppTheme.surfaceBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? admin_theme.AppTheme.logoGreen
                : admin_theme.AppTheme.cardBorder,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected
                  ? admin_theme.AppTheme.logoGreen
                  : admin_theme.AppTheme.subtleLabel,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: admin_theme.AppTheme.blackText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: admin_theme.AppTheme.subtleLabel,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                size: 18,
                color: admin_theme.AppTheme.logoGreen,
              ),
          ],
        ),
      ),
    );
  }
}
