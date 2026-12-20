import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../core/theme/fstp_theme.dart';

/// Live camera preview with a capture button.
///
/// Used for BOTH the number-plate scan and the vehicle photo. When the camera
/// is blocked (permission denied / no camera) it explains why and calls
/// [onUnavailable] so the screen can offer manual entry instead.
class CameraCaptureView extends StatefulWidget {
  const CameraCaptureView({
    super.key,
    required this.onCapture,
    this.captureLabel = 'Capture',
    this.resolution = ResolutionPreset.medium,
    this.onUnavailable,
    this.hint,
  });

  final Future<void> Function(XFile file) onCapture;
  final String captureLabel;
  final ResolutionPreset resolution;
  final void Function(String reason)? onUnavailable;
  final String? hint;

  @override
  State<CameraCaptureView> createState() => _CameraCaptureViewState();
}

class _CameraCaptureViewState extends State<CameraCaptureView> {
  CameraController? _controller;
  String? _error;
  bool _initialising = true;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _initialising = true;
      _error = null;
    });
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _fail('No camera was found on this device.');
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        widget.resolution,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _initialising = false;
      });
    } on CameraException catch (e) {
      final denied = e.code.toLowerCase().contains('denied') ||
          e.code.toLowerCase().contains('permission');
      _fail(denied
          ? 'Camera permission is denied. Allow camera access for this app '
              '(or in the browser address bar), then try again.'
          : 'The camera could not be started (${e.description ?? e.code}).');
    } catch (_) {
      _fail('The camera could not be started. '
          'Allow camera access and try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _initialising = false;
    });
    widget.onUnavailable?.call(message);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _capturing) return;
    setState(() => _capturing = true);
    try {
      final file = await c.takePicture();
      await widget.onCapture(file);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Could not take the picture. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialising) {
      return const _CameraBox(
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return _CameraBox(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.no_photography_outlined,
                  size: 38, color: FstpColors.criticalRed),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _init,
                icon: const Icon(Icons.refresh),
                label: const Text('Try camera again'),
              ),
            ],
          ),
        ),
      );
    }

    final c = _controller!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            alignment: Alignment.center,
            children: [
              CameraPreview(c),
              if (widget.hint != null)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      widget.hint!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _capturing ? null : _capture,
          icon: _capturing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.camera_alt_outlined),
          label: Text(_capturing ? 'Please wait...' : widget.captureLabel),
        ),
      ],
    );
  }
}

class _CameraBox extends StatelessWidget {
  const _CameraBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FstpColors.cardBorder),
      ),
      child: child,
    );
  }
}
