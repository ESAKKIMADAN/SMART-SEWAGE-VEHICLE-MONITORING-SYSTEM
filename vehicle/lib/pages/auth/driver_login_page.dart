import 'package:flutter/material.dart';

import '../../core/config/demo_presentation.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';
import '../scanner/live_vehicle_scanner_page.dart';

/// Driver login using Live Number Plate Scanner (username) + PIN (password).
class DriverLoginPage extends StatefulWidget {
  const DriverLoginPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<DriverLoginPage> createState() => _DriverLoginPageState();
}

class _DriverLoginPageState extends State<DriverLoginPage> {
  final _plateController = TextEditingController();
  final _pinController = TextEditingController();
  final _pinFocusNode = FocusNode();
  bool _scanningPlate = false;
  bool _obscurePin = true;

  @override
  void dispose() {
    _plateController.dispose();
    _pinController.dispose();
    _pinFocusNode.dispose();
    super.dispose();
  }

  Future<void> _scanNumberPlate() async {
    setState(() => _scanningPlate = true);
    try {
      final result = await Navigator.of(context).push<LiveScanOutput>(
        MaterialPageRoute(
          builder: (_) => LiveVehicleScannerPage(
            mode: ScannerMode.plateLogin,
            strings: widget.store.strings,
            allowDemoFallback:
                DemoPresentation.enabled || !widget.store.repository.isRemote,
          ),
        ),
      );
      if (!mounted || result == null) return;
      setState(() {
        _plateController.text = result.detectedPlate;
      });
      _pinFocusNode.requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.store.strings.plateScanned}: ${result.detectedPlate}',
          ),
        ),
      );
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

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/tn_logo.png',
              height: 28,
              width: 28,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                s.appShortTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          LanguageToggleButton(store: store),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Image.asset(
                        'assets/images/tn_logo.png',
                        height: 76,
                        width: 76,
                      ),
                    ),
                  ),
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
                            hintText: 'TN-19-SV-1042',
                            prefixIcon: const Icon(Icons.directions_car),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _pinController,
                          focusNode: _pinFocusNode,
                          obscureText: _obscurePin,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) {
                            if (!store.isBusy) _submitLogin();
                          },
                          decoration: InputDecoration(
                            labelText: s.pinLabel,
                            hintText: '1234',
                            prefixIcon: const Icon(Icons.pin),
                            suffixIcon: IconButton(
                              tooltip: _obscurePin ? 'Show PIN' : 'Hide PIN',
                              onPressed: () =>
                                  setState(() => _obscurePin = !_obscurePin),
                              icon: Icon(
                                _obscurePin
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        if (DemoPresentation.enabled ||
                            !store.repository.isRemote) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5EC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFCDE7D5),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Demo: ${DemoPresentation.demoVehiclePlate}  •  PIN: ${DemoPresentation.demoDriverPin}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () {
                                    store.clearMessages();
                                    setState(() {
                                      _plateController.text =
                                          DemoPresentation.demoVehiclePlate;
                                      _pinController.text =
                                          DemoPresentation.demoDriverPin;
                                    });
                                  },
                                  child: Text(
                                    s.t('Demo Fill', 'டெமோ நிரப்பு'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0B6E31),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 48,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0B6E31),
                            ),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
