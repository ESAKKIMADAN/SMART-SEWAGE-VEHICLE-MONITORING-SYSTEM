import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/fstp_theme.dart';
import '../../services/fstp_repository.dart';
import '../../services/fstp_store.dart';
import '../../widgets/camera_capture.dart';
import '../../widgets/fstp_widgets.dart';
import '../verification/disposal_verification_page.dart';

/// Step 4 - Arrival: vehicle photo, quantity and remarks. Reach time is saved
/// automatically and a Visit ID is created when the guard taps Save.
class ArrivalPage extends StatefulWidget {
  const ArrivalPage({super.key, required this.store, required this.check});

  final FstpStore store;
  final VehicleCheck check;

  @override
  State<ArrivalPage> createState() => _ArrivalPageState();
}

class _ArrivalPageState extends State<ArrivalPage> {
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  final _skipReasonCtrl = TextEditingController();

  Uint8List? _photo;
  bool _cameraBlocked = false;
  bool _skipPhoto = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _remarksCtrl.dispose();
    _skipReasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _onPhoto(XFile file) async {
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photo = bytes;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return; // Save tapped twice -> only one visit
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_photo == null && !(_cameraBlocked && _skipPhoto)) {
      setState(() => _error = 'Take the vehicle photo before saving.');
      return;
    }
    if (_photo == null && _skipReasonCtrl.text.trim().length < 3) {
      setState(() => _error = 'Write why the photo could not be taken.');
      return;
    }

    setState(() => _saving = true);
    try {
      final visit = await widget.store.saveArrival(
        check: widget.check,
        quantityLitres: int.parse(_qtyCtrl.text.trim()),
        remarks: _remarksCtrl.text,
        photo: _photo,
        photoSkipReason: _photo == null ? _skipReasonCtrl.text.trim() : null,
      );
      if (!mounted) return;
      final banner = widget.store.takeBanner();
      if (banner != null) showSnack(context, banner);
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) =>
            PaymentVerificationPage(store: widget.store, visitId: visit.id),
      ));
    } on FstpException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.check.vehicle!;

    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle arrival')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              title: widget.check.plateDisplay,
              child: Column(
                children: [
                  KeyValueRow(label: 'Driver', value: v.driverName, bold: true),
                  KeyValueRow(label: 'Phone', value: v.driverPhone),
                  KeyValueRow(label: 'Owner', value: v.ownerName),
                ],
              ),
            ),

            // Photo ---------------------------------------------------------------
            SectionCard(
              title: '1. Vehicle photo',
              trailing: _photo != null
                  ? const StatusPill(label: 'Taken', tone: PillTone.success)
                  : const StatusPill(label: 'Required', tone: PillTone.warning),
              child: _photo != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(_photo!, fit: BoxFit.cover, height: 220),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _saving
                              ? null
                              : () => setState(() => _photo = null),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retake photo'),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CameraCaptureView(
                          captureLabel: 'Take vehicle photo',
                          hint: 'Show the whole vehicle and its number plate',
                          onCapture: _onPhoto,
                          onUnavailable: (_) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) setState(() => _cameraBlocked = true);
                            });
                          },
                        ),
                        if (_cameraBlocked) ...[
                          const SizedBox(height: 10),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _skipPhoto,
                            onChanged: (b) => setState(() => _skipPhoto = b ?? false),
                            title: const Text(
                              'Camera is not working - continue without photo',
                              style: TextStyle(fontSize: 13.5),
                            ),
                            subtitle: const Text(
                              'The reason is saved in the log.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          if (_skipPhoto)
                            TextField(
                              controller: _skipReasonCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Why no photo? (required)',
                              ),
                            ),
                        ],
                      ],
                    ),
            ),

            // Quantity / remarks --------------------------------------------------
            SectionCard(
              title: '2. Quantity & remarks',
              child: Column(
                children: [
                  TextFormField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Quantity received (litres) *',
                      helperText: v.capacityLitres > 0
                          ? 'Tanker capacity: ${v.capacityLitres} L'
                          : null,
                      suffixText: 'L',
                    ),
                    validator: (value) {
                      final n = int.tryParse((value ?? '').trim());
                      if (n == null || n <= 0) return 'Enter the quantity in litres';
                      if (v.capacityLitres > 0 && n > v.capacityLitres) {
                        return 'More than the tanker capacity (${v.capacityLitres} L)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _remarksCtrl,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Remarks (optional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),

            const InfoBanner(
              icon: Icons.schedule,
              text: 'Reach time is saved automatically when you tap Save. '
                  'A Visit ID is created.',
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              InfoBanner(text: _error!, tone: PillTone.critical),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 58)),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: Colors.white),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save arrival & get payment QR'),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Tapping Save twice never creates two visits.',
                style: TextStyle(fontSize: 11.5, color: FstpColors.subtleLabel),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
