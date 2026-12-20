import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Step 1: Vehicle login created by Admin. Shows vehicle number and driver name after login.
class DriverLoginPage extends StatefulWidget {
  const DriverLoginPage({super.key, required this.store});

  final DriverStore store;

  @override
  State<DriverLoginPage> createState() => _DriverLoginPageState();
}

class _DriverLoginPageState extends State<DriverLoginPage> {
  final _plateController = TextEditingController();
  final _pinController = TextEditingController();
  bool _obscurePin = true;

  @override
  void dispose() {
    _plateController.dispose();
    _pinController.dispose();
    super.dispose();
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
            Image.asset('assets/images/tn_logo.png', height: 28, width: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.appShortTitle, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [LanguageToggleButton(store: store)],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Image.asset(
                  'assets/images/tn_logo.png',
                  height: 76,
                  width: 76,
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: s.driverSignIn,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _plateController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: s.plateNumberLabel,
                        hintText: 'TN-19-SV-1042',
                        prefixIcon: const Icon(Icons.local_shipping_outlined),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _pinController,
                      obscureText: _obscurePin,
                      keyboardType: TextInputType.number,
                      onSubmitted: (_) {
                        if (!store.isBusy) _submitLogin();
                      },
                      decoration: InputDecoration(
                        labelText: s.pinLabel,
                        hintText: '1234',
                        prefixIcon: const Icon(Icons.pin),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscurePin = !_obscurePin),
                          icon: Icon(
                            _obscurePin
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    if (!store.repository.isRemote) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5EC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFCDE7D5)),
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Demo: TN-19-SV-1042 • PIN: 1234',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _plateController.text = 'TN-19-SV-1042';
                                  _pinController.text = '1234';
                                });
                                _submitLogin();
                              },
                              child: const Text('Fill'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (store.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        store.errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 54,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0B6E31),
                        ),
                        onPressed: store.isBusy ? null : _submitLogin,
                        child: store.isBusy
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Sign In',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
