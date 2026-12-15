import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/fstp_theme.dart';
import '../../core/utils/plate_utils.dart';
import '../../services/fstp_repository.dart';
import '../../services/fstp_store.dart';
import '../../services/plate_ocr.dart';
import '../../widgets/camera_capture.dart';
import '../../widgets/fstp_widgets.dart';
import 'vehicle_check_page.dart';

/// Step 2 - Scan vehicle number.
///
/// The camera reads the number plate. The security guard ALWAYS sees the
/// result in an editable box and can correct it - or type it manually when the
/// plate is blurred or dirty, or the camera is blocked.
class PlateScanPage extends StatefulWidget {
  const PlateScanPage({super.key, required this.store, this.startManual = false});

  final FstpStore store;
  final bool startManual;

  @override
  State<PlateScanPage> createState() => _PlateScanPageState();
}

class _PlateScanPageState extends State<PlateScanPage> {
  final _plateCtrl = TextEditingController();
  late bool _manual = widget.startManual;
  bool _reading = false;
  bool _checking = false;
  String? _scannedPlate; // what the camera read (extracted plate)
  String? _message;
  PillTone _messageTone = PillTone.info;

  @override
  void dispose() {
    _plateCtrl.dispose();
    super.dispose();
  }

  Future<void> _onCaptured(XFile file) async {
    setState(() {
      _reading = true;
      _message = null;
    });
    String raw = '';
    try {
      raw = await readPlateText(file);
    } catch (_) {}
    final plate = PlateUtils.extractFromText(raw);
    if (!mounted) return;
    setState(() {
      _reading = false;
      if (plate != null) {
        _scannedPlate = plate;
        _plateCtrl.text = plate;
        _message = 'Camera read $plate. Check it against the real plate and '
            'correct it if anything is wrong.';
        _messageTone = PillTone.info;
      } else {
        _scannedPlate = null;
        _message = 'The plate could not be read clearly (blurred, dirty or poor '
            'light). Scan again, or type the number below.';
        _messageTone = PillTone.warning;
      }
    });
  }

  void _cameraUnavailable(String reason) {
    // Camera permission denied / no camera: fall back to typing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _message = '$reason You can still type the number.';
        _messageTone = PillTone.warning;
      });
    });
  }

  Future<void> _check() async {
    if (_checking) return; // double tap -> one lookup
    final text = _plateCtrl.text.trim();
    if (PlateUtils.compact(text).length < 4) {
      showSnack(context, 'Enter the vehicle number first.', error: true);
      return;
    }
    setState(() => _checking = true);
    try {
      final check = await widget.store.checkVehicle(
        text,
        scannedText: _scannedPlate,
      );
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => VehicleCheckPage(store: widget.store, check: check),
      ));
    } on FstpException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Could not check the vehicle. Try again.', error: true);
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = PlateUtils.compact(_plateCtrl.text);
    final formatOk = PlateUtils.isValidFormat(_plateCtrl.text);

    return Scaffold(
      appBar: AppBar(title: const Text('Scan vehicle number')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.camera_alt_outlined),
                label: Text('Camera'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.keyboard_alt_outlined),
                label: Text('Type number'),
              ),
            ],
            selected: {_manual},
            onSelectionChanged: (s) => setState(() => _manual = s.first),
          ),
          const SizedBox(height: 14),
          if (!_manual) ...[
            CameraCaptureView(
              captureLabel: 'Scan number plate',
              resolution: ResolutionPreset.high,
              hint: 'Keep the number plate inside the frame',
              onCapture: _onCaptured,
              onUnavailable: _cameraUnavailable,
            ),
            if (_reading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              const Text('Reading the plate...',
                  style: TextStyle(color: FstpColors.subtleLabel)),
            ],
          ],
          if (_message != null) ...[
            const SizedBox(height: 12),
            InfoBanner(text: _message!, tone: _messageTone),
          ],
          const SizedBox(height: 16),
          SectionCard(
            title: 'Vehicle number',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _plateCtrl,
                  autofocus: widget.startManual,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 \-]')),
                    LengthLimitingTextInputFormatter(14),
                  ],
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _check(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Check / correct the number',
                    hintText: 'TN-19-SV-1042',
                    suffixIcon: _plateCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() {
                              _plateCtrl.clear();
                              _scannedPlate = null;
                            }),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                if (compact.isNotEmpty)
                  Row(
                    children: [
                      Icon(
                        formatOk ? Icons.check_circle : Icons.error_outline,
                        size: 16,
                        color: formatOk
                            ? FstpColors.successGreen
                            : FstpColors.warningOrange,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          formatOk
                              ? 'Will be checked as ${PlateUtils.format(compact)}'
                              : 'Does not look like a normal plate (e.g. TN-19-SV-1042). '
                                  'Check it again.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: formatOk
                                ? FstpColors.successGreen
                                : FstpColors.warningOrange,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: _checking || compact.length < 4 ? null : _check,
            icon: _checking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.fact_check_outlined),
            label: Text(_checking ? 'Checking...' : 'Check vehicle'),
          ),
        ],
      ),
    );
  }
}
