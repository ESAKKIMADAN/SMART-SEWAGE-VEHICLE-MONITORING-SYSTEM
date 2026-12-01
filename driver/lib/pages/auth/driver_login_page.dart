import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Simple government driver sign-in page with Tamil / English toggle.
class DriverLoginPage extends StatefulWidget {
  const DriverLoginPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<DriverLoginPage> createState() => _DriverLoginPageState();
}

class _DriverLoginPageState extends State<DriverLoginPage> {
  final _emailController =
      TextEditingController(text: 'madan.driver@chengalpattu.gov.in');
  final _passwordController = TextEditingController(text: 'demo1234');
  late final TextEditingController _urlController;
  late final TextEditingController _anonKeyController;
  bool _useSupabase = false;
  bool _showServerSettings = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.store.config.supabaseUrl,
    );
    _anonKeyController = TextEditingController(
      text: widget.store.config.supabaseAnonKey,
    );
    _useSupabase = widget.store.repository.isRemote;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _urlController.dispose();
    _anonKeyController.dispose();
    super.dispose();
  }

  Future<void> _submitSignIn() async {
    await widget.store.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  Future<void> _applyBackendSettings() async {
    await widget.store.configureBackend(
      supabaseUrl: _urlController.text,
      supabaseAnonKey: _anonKeyController.text,
      useSupabase: _useSupabase,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.appShortTitle),
        actions: [
          LanguageToggleButton(store: store),
        ],
      ),
      body: Column(
        children: [
          GovernmentBanner(strings: s),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: s.driverSignIn,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: s.emailLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: s.passwordLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: store.isBusy ? null : _submitSignIn,
                            child: store.isBusy
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    s.signInButton,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                          ),
                        ),
                        if (store.errorMessage != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            store.errorMessage!,
                            style: TextStyle(color: Colors.red.shade800),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(
                          () => _showServerSettings = !_showServerSettings,
                        );
                      },
                      icon: const Icon(Icons.settings, size: 18),
                      label: Text(s.serverSettings),
                    ),
                  ),
                  if (_showServerSettings)
                    SectionCard(
                      title: s.serverSettings,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(s.useLiveServer),
                            value: _useSupabase,
                            onChanged: (v) => setState(() => _useSupabase = v),
                          ),
                          TextField(
                            controller: _urlController,
                            decoration: const InputDecoration(
                              labelText: 'Supabase URL',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _anonKeyController,
                            decoration: const InputDecoration(
                              labelText: 'Supabase Key',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed:
                                store.isBusy ? null : _applyBackendSettings,
                            child: Text(s.applySettings),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
