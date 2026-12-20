import 'package:flutter/material.dart';

import '../../core/fstp_config.dart';
import '../../core/theme/fstp_theme.dart';
import '../../services/fstp_store.dart';
import '../../services/local_fstp_repository.dart';
import '../../widgets/fstp_widgets.dart';

/// Step 1 - Login. The security guard signs in with the FSTP login created by
/// Admin. After login the app shows ONLY that FSTP.
class FstpLoginPage extends StatefulWidget {
  const FstpLoginPage({super.key, required this.store});

  final FstpStore store;

  @override
  State<FstpLoginPage> createState() => _FstpLoginPageState();
}

class _FstpLoginPageState extends State<FstpLoginPage> {
  final _idCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _idCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return; // double tap -> one sign-in
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.store.signIn(_idCtrl.text, _pwCtrl.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _fill(String id) async {
    if (_busy) return;
    setState(() {
      _idCtrl.text = id;
      _pwCtrl.text = LocalFstpRepository.demoPassword;
      _busy = true;
      _error = null;
    });
    final err = await widget.store.signInDemo(id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final demo = widget.store.isDemo;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: FstpColors.lightGreenCard,
                        shape: BoxShape.circle,
                        border: Border.all(color: FstpColors.lightGreenBorder),
                      ),
                      child: const FstpLogo(size: 54),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    FstpConfig.appName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'FSTP gate - vehicle arrival & payment',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: FstpColors.subtleLabel),
                  ),
                  const SizedBox(height: 22),
                  if (demo) ...[
                    const InfoBanner(
                      tone: PillTone.warning,
                      title: 'DEMO MODE',
                      text: 'Test data only. No real vehicles, no real money. '
                          'Connect Supabase to go live.',
                    ),
                    const SizedBox(height: 12),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Sign in',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Use the FSTP login created by your Panchayat Admin.',
                            style: TextStyle(
                                fontSize: 12.5, color: FstpColors.subtleLabel),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _idCtrl,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.characters,
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'FSTP Login ID',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _pwCtrl,
                            obscureText: _obscure,
                            autocorrect: false,
                            enableSuggestions: false,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _obscure ? 'Show' : 'Hide',
                                icon: Icon(_obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            InfoBanner(text: _error!, tone: PillTone.critical),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Sign in'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ...[
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Demo test accounts',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Tap one to fill the form. Password: '
                              '${LocalFstpRepository.demoPassword}',
                              style: TextStyle(
                                  fontSize: 12, color: FstpColors.subtleLabel),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final id in const [
                                  'FSTP-MMN-001',
                                  'FSTP-MMN-002',
                                  'FSTP-MMN-003',
                                  'FSTP-MMN-004',
                                  'FSTP-MMN-005',
                                ])
                                  ActionChip(
                                    label: Text(
                                      id == 'FSTP-MMN-005'
                                          ? '$id (deactivated)'
                                          : id,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onPressed: () => _fill(id),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
