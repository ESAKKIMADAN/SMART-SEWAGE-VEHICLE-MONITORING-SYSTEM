import 'package:flutter/material.dart';
import 'package:sewage_vehicle_app/app.dart';
import 'package:sewage_vehicle_app/services/driver_backend_repository.dart';
import 'package:sewage_vehicle_app/services/driver_store.dart';
import 'package:sewage_vehicle_app/services/local_driver_repository.dart';
import 'package:sewage_vehicle_app/services/supabase_driver_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ssvms_fstp/app.dart';
import 'package:ssvms_fstp/services/fstp_repository.dart';
import 'package:ssvms_fstp/services/fstp_store.dart';
import 'package:ssvms_fstp/services/local_fstp_repository.dart';
import 'package:ssvms_fstp/services/payment_gateway.dart';
import 'package:ssvms_fstp/services/supabase_fstp_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  const url = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  const key = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
  final hasSupabase = url.isNotEmpty && key.isNotEmpty;
  if (hasSupabase) {
    await Supabase.initialize(url: url, publishableKey: key);
  }
  runApp(MobileGateApp(prefs: prefs, hasSupabase: hasSupabase));
}

enum _PortalChoice { none, driver, fstp }

class MobileGateApp extends StatefulWidget {
  const MobileGateApp({
    super.key,
    required this.prefs,
    required this.hasSupabase,
  });

  final SharedPreferences prefs;
  final bool hasSupabase;

  @override
  State<MobileGateApp> createState() => _MobileGateAppState();
}

class _MobileGateAppState extends State<MobileGateApp> {
  final _userCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  _PortalChoice _choice = _PortalChoice.none;
  DriverStore? _driverStore;
  FstpStore? _fstpStore;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _userCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  void _onDriverChanged() {
    if (_choice == _PortalChoice.driver &&
        _driverStore != null &&
        !_driverStore!.isSignedIn) {
      _driverStore!.removeListener(_onDriverChanged);
      if (mounted) {
        setState(() {
          _driverStore = null;
          _choice = _PortalChoice.none;
        });
      }
    }
  }

  void _onFstpChanged() {
    if (_choice == _PortalChoice.fstp &&
        _fstpStore != null &&
        _fstpStore!.session == null) {
      _fstpStore!.removeListener(_onFstpChanged);
      if (mounted) {
        setState(() {
          _fstpStore = null;
          _choice = _PortalChoice.none;
        });
      }
    }
  }

  Future<void> _signInUnified() async {
    final user = _userCtrl.text.trim().toUpperCase();
    final pin = _pinCtrl.text.trim();
    if (user.isEmpty || pin.isEmpty) {
      setState(() => _error = 'Enter username (Vehicle No. or FSTP ID) and 4-digit PIN.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (user.startsWith('FSTP')) {
        final FstpRepository repo = widget.hasSupabase
            ? SupabaseFstpRepository(Supabase.instance.client)
            : LocalFstpRepository(widget.prefs);
        FstpStore store = FstpStore(
          repository: repo,
          gateway: MockPaymentGateway(repo),
          prefs: widget.prefs,
        );
        String? err = await store.signIn(user, pin);
        if (err != null) {
          store.dispose();
          final localRepo = LocalFstpRepository(widget.prefs);
          store = FstpStore(
            repository: localRepo,
            gateway: MockPaymentGateway(localRepo),
            prefs: widget.prefs,
          );
          err = await store.signInDemo(user);
        }
        if (err != null) {
          store.dispose();
          if (mounted) setState(() => _error = err);
          return;
        }
        if (!mounted) return;
        store.addListener(_onFstpChanged);
        setState(() {
          _fstpStore = store;
          _choice = _PortalChoice.fstp;
        });
      } else {
        final config = DriverStore.loadSavedBackendConfig(widget.prefs);
        final DriverBackendRepository repo = widget.hasSupabase
            ? SupabaseDriverRepository(Supabase.instance.client)
            : LocalDriverRepository(widget.prefs);
        DriverStore store = DriverStore(
          prefs: widget.prefs,
          repository: repo,
          config: config,
        );
        bool ok = await store.signInWithPlateAndPin(
          vehicleNumber: user,
          pin: pin,
        );
        if (!ok && widget.hasSupabase) {
          store.dispose();
          store = DriverStore(
            prefs: widget.prefs,
            repository: LocalDriverRepository(widget.prefs),
            config: config,
          );
          ok = await store.signInWithPlateAndPin(
            vehicleNumber: user == 'TN-19-M-1023' ? 'TN-19-SV-1042' : user,
            pin: pin,
          );
        }
        if (!ok) {
          if (mounted) {
            setState(() => _error = store.errorMessage ?? 'Invalid vehicle or PIN.');
          }
          store.dispose();
          return;
        }
        if (!mounted) return;
        store.addListener(_onDriverChanged);
        setState(() {
          _driverStore = store;
          _choice = _PortalChoice.driver;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _quickLogin(String user, String pin) {
    _userCtrl.text = user;
    _pinCtrl.text = pin;
    _signInUnified();
  }

  @override
  Widget build(BuildContext context) {
    if (_choice == _PortalChoice.driver && _driverStore != null) {
      return DriverApp(store: _driverStore!);
    }
    if (_choice == _PortalChoice.fstp && _fstpStore != null) {
      return FstpApp(store: _fstpStore!);
    }
    return MaterialApp(
      title: 'SSVMS Field App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B6E31)),
        useMaterial3: true,
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFFF6F8F7),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              margin: const EdgeInsets.all(20),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Image.asset(
                        'assets/images/tn_logo.png',
                        height: 72,
                        width: 72,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'SSVMS Unified Field Login',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Enter Vehicle No. or FSTP Username + 4-digit PIN',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _userCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Username (Vehicle No. or FSTP ID)',
                        hintText: 'TN-19-SV-1042 or FSTP-MMN-001',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pinCtrl,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        labelText: '4-Digit PIN / Password',
                        hintText: '1234',
                        prefixIcon: Icon(Icons.lock_outline),
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0B6E31),
                        ),
                        onPressed: _busy ? null : _signInUnified,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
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
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        ActionChip(
                          label: const Text('Driver: TN-19-SV-1042 (1234)'),
                          onPressed: _busy
                              ? null
                              : () => _quickLogin('TN-19-SV-1042', '1234'),
                        ),
                        ActionChip(
                          label: const Text('FSTP: FSTP-MMN-001 (1234)'),
                          onPressed: _busy
                              ? null
                              : () => _quickLogin('FSTP-MMN-001', '1234'),
                        ),
                      ],
                    ),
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
