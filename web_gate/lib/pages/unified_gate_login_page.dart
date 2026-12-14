import 'package:flutter/material.dart';
import 'package:panchayat_admin/core/theme/app_theme.dart' as admin_theme;
import 'package:super_admin/services/demo_repository.dart' as sa_demo;

import '../core/demo_presentation.dart';
import '../services/web_gate_controller.dart';

/// Unified Web Gate Sign-In page requiring Login ID / Email + Password for
/// the single Super Admin and all Super-Admin-created Panchayat Admins.
class UnifiedGateLoginPage extends StatefulWidget {
  const UnifiedGateLoginPage({super.key, required this.controller});

  final WebGateController controller;

  @override
  State<UnifiedGateLoginPage> createState() => _UnifiedGateLoginPageState();
}

class _UnifiedGateLoginPageState extends State<UnifiedGateLoginPage> {
  final _idCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    widget.controller.refreshLiveDemoAvailability();
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await widget.controller.signInWithIdAndPassword(
      identifier: _idCtrl.text,
      password: _passwordCtrl.text,
    );
  }

  void _fillDemoCredentials(String loginId, String password) {
    setState(() {
      _idCtrl.text = loginId;
      _passwordCtrl.text = password;
    });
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
                demo ? 'ID & Pass Gate' : 'Supabase Live',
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
              constraints: const BoxConstraints(maxWidth: 600),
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
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: admin_theme.AppTheme.blackText,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Single Super Admin • Panchayat Admins Provisioned by Super Admin',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: admin_theme.AppTheme.subtleLabel,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _idCtrl,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(
                          labelText: 'Login ID or Email',
                          hintText: 'SUPER-ADMIN or CGL-ADMIN-01',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submit(),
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
                      const SizedBox(height: 10),
                      const Text(
                        'Only 1 Super Admin account exists. Panchayat Admin logins are created and managed inside the Super Admin portal.',
                        style: TextStyle(
                          fontSize: 12,
                          color: admin_theme.AppTheme.subtleLabel,
                        ),
                      ),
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
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: admin_theme.AppTheme.logoGreen,
                            foregroundColor: Colors.white,
                            iconColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          onPressed: ctrl.isBusy ? null : _submit,
                          icon: ctrl.isBusy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.login_rounded, color: Colors.white),
                          label: const Text(
                            'Sign In with ID & Password',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      if (DemoGatePresentation.enabled || demo) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: admin_theme.AppTheme.lightGreenCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: admin_theme.AppTheme.lightGreenBorder,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Demo Auto-Fill (Click to Fill ID & Password)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: admin_theme.AppTheme.blackText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.shield_outlined,
                                      size: 16,
                                      color: admin_theme.AppTheme.logoGreen,
                                    ),
                                    label: const Text(
                                      'Demo: Super Admin (${sa_demo.DemoRepository.superAdminLoginId})',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    onPressed: () => _fillDemoCredentials(
                                      sa_demo.DemoRepository.superAdminLoginId,
                                      sa_demo.DemoRepository.superAdminPassword,
                                    ),
                                  ),
                                  for (final acct in ctrl.demoPanchayatAdmins)
                                    if (ctrl.isDemoIdAvailable(acct.loginId))
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.admin_panel_settings_outlined,
                                          size: 16,
                                          color: admin_theme.AppTheme.logoGreen,
                                        ),
                                        label: Text(
                                          'Demo: ${acct.loginId}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                        onPressed: () => _fillDemoCredentials(
                                          acct.loginId,
                                          acct.password,
                                        ),
                                      ),
                                ],
                              ),
                              if (!demo &&
                                  !ctrl.demoPanchayatAdmins.any(
                                    (a) => ctrl.isDemoIdAvailable(a.loginId),
                                  )) ...[
                                const SizedBox(height: 8),
                                const Text(
                                  'Panchayat Admin accounts (e.g. CGL-ADMIN-01) are created inside SUPER-ADMIN -> Panchayat & Admin Accounts -> Key icon.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: admin_theme.AppTheme.subtleLabel,
                                  ),
                                ),
                              ],
                            ],
                          ),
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
