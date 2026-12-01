import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Driver login using Number Plate Scan (username) + PIN (password).
class DriverLoginPage extends StatefulWidget {
  const DriverLoginPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<DriverLoginPage> createState() => _DriverLoginPageState();
}

class _DriverLoginPageState extends State<DriverLoginPage> {
  final ImagePicker _picker = ImagePicker();
  final _plateController = TextEditingController(text: 'TN-19-SV-1042');
  final _pinController = TextEditingController(text: '1234');
  late final TextEditingController _urlController;
  late final TextEditingController _anonKeyController;
  bool _useSupabase = false;
  bool _showServerSettings = false;
  bool _scanningPlate = false;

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
    _plateController.dispose();
    _pinController.dispose();
    _urlController.dispose();
    _anonKeyController.dispose();
    super.dispose();
  }

  Future<void> _scanNumberPlate() async {
    setState(() => _scanningPlate = true);
    try {
      Uint8List bytes;
      if (kIsWeb) {
        // Web demo fallback simulates scanning the vehicle plate via OCR text.
        bytes = Uint8List.fromList(utf8.encode('TN-19-SV-1042'));
      } else {
        final photo = await _picker.pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.rear,
          imageQuality: 80,
          maxWidth: 1600,
        );
        if (photo == null) return;
        bytes = await photo.readAsBytes();
      }

      final detected = await widget.store.scanPlateFromImage(
        bytes,
        fallbackText: kIsWeb ? 'TN-19-SV-1042' : null,
      );

      if (!mounted) return;
      if (detected != null) {
        _plateController.text = detected;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${widget.store.strings.plateScanned}: $detected')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.store.strings.t(
                'Plate not clear. Please type vehicle number or scan again.',
                'நம்பர் பிளேட் தெளிவில்லை. மீண்டும் ஸ்கேன் செய்யவும் அல்லது தட்டச்சு செய்யவும்.',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _scanningPlate = false);
    }
  }

  Future<void> _submitLogin() async {
    await widget.store.signInWithPlateAndPin(
      vehicleNumber: _plateController.text,
      pin: _pinController.text,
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
                        SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: _scanningPlate ? null : _scanNumberPlate,
                            icon: const Icon(Icons.document_scanner),
                            label: Text(s.scanNumberPlate),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _plateController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: s.plateNumberLabel,
                            prefixIcon: const Icon(Icons.directions_car),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _pinController,
                          obscureText: true,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: s.pinLabel,
                            prefixIcon: const Icon(Icons.pin),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: store.isBusy ? null : _submitLogin,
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
