import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/config/demo_presentation.dart';
import '../../core/l10n/app_strings.dart';
import '../../services/vehicle_ml_service.dart';

enum ScannerMode {
  plateLogin,
  disposalVerify,
}

class LiveScanOutput {
  const LiveScanOutput({
    required this.detectedPlate,
    this.mlResult,
    this.samplePhotoBytes,
    this.samplePhotoFileName,
  });

  final String detectedPlate;
  final MlVerificationResult? mlResult;
  final Uint8List? samplePhotoBytes;
  final String? samplePhotoFileName;
}

/// Full-screen live camera scanner page (like a QR/ANPR scanner).
/// Never opens a file picker or uploads images: continuously evaluates live
/// camera frames for sewage tanker + exact plate + anti-spoofing, then
/// auto-advances ("goes next") as soon as verified.
class LiveVehicleScannerPage extends StatefulWidget {
  const LiveVehicleScannerPage({
    super.key,
    required this.mode,
    required this.strings,
    this.expectedVehicleNumber = '',
    this.disposalSiteName = '',
    this.isInsideDisposalGeofence = true,
    this.allowDemoFallback = false,
  });

  final ScannerMode mode;
  final AppStrings strings;
  final String expectedVehicleNumber;
  final String disposalSiteName;
  final bool isInsideDisposalGeofence;
  final bool allowDemoFallback;

  @override
  State<LiveVehicleScannerPage> createState() => _LiveVehicleScannerPageState();
}

class _LiveVehicleScannerPageState extends State<LiveVehicleScannerPage>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  Timer? _scanTimer;
  late final AnimationController _beamController;

  bool _initializing = true;
  bool _isProcessingFrame = false;
  bool _streamingActive = false;
  bool _flashOn = false;
  bool _zoom2x = false;
  bool _completed = false;
  bool _sessionVehicleOk = false;
  bool _sessionPlateOk = false;
  int _streamErrorCount = 0;
  int _sensorOrientation = 90;
  DateTime _lastStreamScanAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _cameraError;

  int _verifiedStreak = 0;
  static const int _requiredDisposalStreak = 2;

  MlVerificationResult? _latestResult;
  String? _latestPlateFound;
  final Set<String> _sessionLabels = <String>{};
  String _liveHint = '';

  bool get _useMobileImageStream =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    VehicleMlService.resetScannerSession();
    _liveHint = widget.mode == ScannerMode.plateLogin
        ? widget.strings.t(
            'Point camera at the number plate only (e.g. TN-19-SV-1042)...',
            'நம்பர் பிளேட் மீது மட்டும் கேமராவை நேராகப் பிடிக்கவும்...',
          )
        : widget.strings.scannerSubtitle;
    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _initCamera();
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _stopStreamQuietly();
    _beamController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _stopStreamQuietly() async {
    final ctrl = _controller;
    if (_streamingActive && ctrl != null && ctrl.value.isStreamingImages) {
      _streamingActive = false;
      try {
        await ctrl.stopImageStream();
      } catch (_) {}
    }
  }

  Future<void> _initCamera() async {
    setState(() {
      _initializing = true;
      _cameraError = null;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _initializing = false;
          _cameraError = widget.strings.t(
            'No live camera found on this device.',
            'இந்த சாதனத்தில் நேரடி கேமரா இல்லை.',
          );
        });
        return;
      }

      final rear = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _sensorOrientation = rear.sensorOrientation;

      final ctrl = CameraController(
        rear,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: _useMobileImageStream
            ? (defaultTargetPlatform == TargetPlatform.android
                ? ImageFormatGroup.nv21
                : ImageFormatGroup.bgra8888)
            : null,
      );
      await ctrl.initialize();
      try {
        await ctrl.setFocusMode(FocusMode.auto);
      } catch (_) {}
      if (!mounted) {
        await ctrl.dispose();
        return;
      }

      setState(() {
        _controller = ctrl;
        _initializing = false;
      });
      await _startLiveScanLoop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _cameraError = widget.strings.t(
          'Camera permission required for live verification ($e)',
          'நேரடி சரிபார்ப்பிற்கு கேமரா அனுமதி தேவை ($e)',
        );
      });
    }
  }

  Future<void> _startLiveScanLoop() async {
    final ctrl = _controller;
    if (ctrl == null) return;

    if (_useMobileImageStream) {
      try {
        _streamingActive = true;
        await ctrl.startImageStream(_onLiveCameraFrame);
        return;
      } catch (_) {
        _streamingActive = false;
      }
    }

    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(
      Duration(milliseconds: widget.mode == ScannerMode.plateLogin ? 650 : 900),
      (_) => _scanCurrentFrame(),
    );
  }

  void _onLiveCameraFrame(CameraImage image) {
    if (!mounted || _completed || _isProcessingFrame) return;
    final now = DateTime.now();
    final minGapMs = widget.mode == ScannerMode.plateLogin ? 350 : 750;
    if (now.difference(_lastStreamScanAt).inMilliseconds < minGapMs) return;
    _lastStreamScanAt = now;
    _processStreamFrame(image);
  }

  Future<void> _processStreamFrame(CameraImage image) async {
    _isProcessingFrame = true;
    try {
      if (widget.mode == ScannerMode.plateLogin) {
        final scanRes = await VehicleMlService.scanPlateFromCameraImage(
          image,
          _sensorOrientation,
        );
        _streamErrorCount = 0;
        if (!mounted || _completed) return;
        await _handlePlateLoginResult(scanRes.plate, scanRes.rawText);
        return;
      }

      _streamErrorCount = 0;
      final res = await VehicleMlService.verifyDisposalCameraImage(
        image: image,
        sensorOrientation: _sensorOrientation,
        expectedVehicleNumber: widget.expectedVehicleNumber,
        isInsideDisposalGeofence: widget.isInsideDisposalGeofence,
        disposalSiteName: widget.disposalSiteName,
      );
      if (!mounted || _completed || res == null) return;
      await _handleDisposalResult(res);
    } catch (_) {
      _streamErrorCount++;
      // If a device chipset fails live NV21 stream conversion, seamlessly switch
      // to periodic file-backed capture without crashing or blocking scanning.
      if (_streamErrorCount >= 2 && _streamingActive) {
        await _stopStreamQuietly();
        if (mounted && !_completed) {
          _scanTimer?.cancel();
          _scanTimer = Timer.periodic(
            Duration(
              milliseconds: widget.mode == ScannerMode.plateLogin ? 900 : 1200,
            ),
            (_) => _scanCurrentFrame(),
          );
        }
      }
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _scanCurrentFrame() async {
    final ctrl = _controller;
    if (!mounted ||
        _completed ||
        _isProcessingFrame ||
        ctrl == null ||
        !ctrl.value.isInitialized) {
      return;
    }

    _isProcessingFrame = true;
    try {
      final shot = await ctrl.takePicture();
      final bytes = await shot.readAsBytes();
      if (!mounted || _completed) return;

      if (widget.mode == ScannerMode.plateLogin) {
        final scanRes = await VehicleMlService.scanPlateWithRaw(bytes);
        if (!mounted || _completed) return;
        await _handlePlateLoginResult(scanRes.plate, scanRes.rawText);
        return;
      }

      final res = await VehicleMlService.verifyDisposalPhoto(
        imageBytes: bytes,
        expectedVehicleNumber: widget.expectedVehicleNumber,
        isInsideDisposalGeofence: widget.isInsideDisposalGeofence,
        disposalSiteName: widget.disposalSiteName,
      );
      if (!mounted || _completed) return;
      await _handleDisposalResult(res);
    } catch (_) {
      // Transient frame grab failure; continue scanning smoothly on next tick.
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _handlePlateLoginResult(String? detected, String rawText) async {
    if (detected != null) {
      _completed = true;
      _scanTimer?.cancel();
      await _stopStreamQuietly();
      if (!mounted) return;
      setState(() {
        _latestPlateFound = detected;
        _liveHint = '${widget.strings.plateScanned}: $detected';
      });
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (mounted) {
        Navigator.of(context).pop(LiveScanOutput(detectedPlate: detected));
      }
      return;
    }

    final seen = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
    setState(() {
      _liveHint = seen.isEmpty
          ? widget.strings.t(
              'Hold camera steady over the number plate (e.g. TN-19-SV-1042)...',
              'நம்பர் பிளேட் மீது கேமராவை நேராகப் பிடிக்கவும்...',
            )
          : widget.strings.t(
              'Reading: "$seen" — show full number plate',
              'படிக்கிறது: "$seen" — முழு பிளேட்டையும் காட்டவும்',
            );
    });
  }

  Future<void> _handleDisposalResult(MlVerificationResult res) async {
    if (!res.livenessPassed) {
      // Spoof detected: immediately reset session progress!
      _sessionVehicleOk = false;
      _sessionPlateOk = false;
      _verifiedStreak = 0;
      _sessionLabels.clear();
    } else {
      if (res.vehicleRecognized) _sessionVehicleOk = true;
      if (res.plateMatched) _sessionPlateOk = true;
      _sessionLabels.addAll(res.detectedLabels.take(2));
    }

    final combinedVehicleOk = res.livenessPassed && _sessionVehicleOk;
    final combinedPlateOk = res.livenessPassed && _sessionPlateOk;
    final combinedFullyOk = combinedVehicleOk &&
        combinedPlateOk &&
        res.livenessPassed &&
        widget.isInsideDisposalGeofence;

    final merged = MlVerificationResult(
      vehicleRecognized: combinedVehicleOk,
      plateMatched: combinedPlateOk,
      livenessPassed: res.livenessPassed,
      atDisposalLocation: widget.isInsideDisposalGeofence,
      confidence: res.confidence,
      detectedLabels: _sessionLabels.isNotEmpty
          ? _sessionLabels.take(4).toList()
          : res.detectedLabels,
      detectedPlate:
          combinedPlateOk ? widget.expectedVehicleNumber : res.detectedPlate,
      spoofReason: res.spoofReason,
      summary: combinedFullyOk
          ? 'Verified: Tanker & Plate ${widget.expectedVehicleNumber} matched at ${widget.disposalSiteName}.'
          : res.summary,
    );

    int nextStreak = _verifiedStreak;
    if (combinedFullyOk) {
      nextStreak++;
    } else {
      nextStreak = 0;
    }

    setState(() {
      _latestResult = merged;
      _latestPlateFound = merged.detectedPlate;
      _verifiedStreak = nextStreak;
      _liveHint = merged.summary;
    });

    if (nextStreak >= _requiredDisposalStreak) {
      _completed = true;
      _scanTimer?.cancel();
      await _stopStreamQuietly();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        Navigator.of(context).pop(
          LiveScanOutput(
            detectedPlate:
                merged.detectedPlate ?? widget.expectedVehicleNumber,
            mlResult: merged,
          ),
        );
      }
    }
  }

  Future<void> _toggleTorch() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || kIsWeb) return;
    try {
      final next = !_flashOn;
      await ctrl.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } catch (_) {}
  }

  Future<void> _toggleZoom() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || kIsWeb) return;
    try {
      final maxZoom = await ctrl.getMaxZoomLevel();
      final nextZoom2x = !_zoom2x;
      await ctrl.setZoomLevel(nextZoom2x ? maxZoom.clamp(1.0, 2.2) : 1.0);
      if (mounted) setState(() => _zoom2x = nextZoom2x);
    } catch (_) {}
  }

  Future<void> _focusAt(TapDownDetails details, BoxConstraints box) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || kIsWeb) return;
    try {
      final nx = (details.localPosition.dx / box.maxWidth).clamp(0.0, 1.0);
      final ny = (details.localPosition.dy / box.maxHeight).clamp(0.0, 1.0);
      await ctrl.setFocusPoint(Offset(nx, ny));
      await ctrl.setExposurePoint(Offset(nx, ny));
    } catch (_) {}
  }

  Future<void> _triggerNoCameraDemo() async {
    if (_completed) return;
    _completed = true;
    _scanTimer?.cancel();
    await _stopStreamQuietly();

    Uint8List? sampleBytes;
    String? sampleFileName;
    if (widget.mode == ScannerMode.disposalVerify) {
      try {
        final data = await rootBundle.load(DemoPresentation.sampleDisposalAsset);
        sampleBytes = data.buffer.asUint8List();
        sampleFileName = DemoPresentation.sampleDisposalFileName;
      } catch (_) {}
    }

    if (!mounted) return;
    final plate = widget.expectedVehicleNumber.isNotEmpty
        ? widget.expectedVehicleNumber
        : DemoPresentation.demoVehiclePlate;
    final ml = MlVerificationResult(
      vehicleRecognized: true,
      plateMatched: true,
      livenessPassed: true,
      atDisposalLocation: widget.isInsideDisposalGeofence,
      confidence: 0.94,
      detectedLabels: const [
        'Sewage Tanker Vehicle (94%)',
        'FSTP Disposal Bay (Sample)',
      ],
      detectedPlate: plate,
      summary:
          'Verified (Sample Picture): Tanker & Plate $plate matched at ${widget.disposalSiteName}.',
    );
    Navigator.of(context).pop(
      LiveScanOutput(
        detectedPlate: plate,
        mlResult: ml,
        samplePhotoBytes: sampleBytes,
        samplePhotoFileName: sampleFileName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final ctrl = _controller;
    final hasPreview =
        !_initializing && ctrl != null && ctrl.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasPreview)
              LayoutBuilder(
                builder: (context, box) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _focusAt(d, box),
                  child: Center(
                    child: CameraPreview(ctrl),
                  ),
                ),
              )
            else
              Container(
                color: const Color(0xFF0B1410),
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: _initializing
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: Color(0xFF22C55E),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              s.t(
                                'Starting live camera scanner...',
                                'நேரடி கேமரா ஸ்கேனர் தொடங்குகிறது...',
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.videocam_off,
                              color: Colors.white70,
                              size: 52,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _cameraError ?? 'Camera unavailable',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _initCamera,
                              style: FilledButton.styleFrom(
                                backgroundColor: DriverApp.logoGreen,
                              ),
                              icon: const Icon(Icons.refresh),
                              label: Text(s.t('Retry Camera', 'மீண்டும் முயற்சி')),
                            ),
                            if (DemoPresentation.enabled ||
                                widget.allowDemoFallback) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: _triggerNoCameraDemo,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white38),
                                ),
                                icon: const Icon(Icons.photo_camera_outlined),
                                label: Text(
                                  widget.mode == ScannerMode.disposalVerify
                                      ? s.t(
                                          'Demo: Use Sample Disposal Picture',
                                          'டெமோ: மாதிரி புகைப்படம் பயன்படுத்து',
                                        )
                                      : s.t(
                                          'Demo: Fill Number Plate',
                                          'டெமோ: நம்பர் பிளேட் நிரப்பு',
                                        ),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ),

            // Center scanner reticle + laser beam
            if (hasPreview)
              Center(
                child: SizedBox(
                  width: 300,
                  height: 220,
                  child: Stack(
                    children: [
                      _ScannerBrackets(
                        color: _completed
                            ? const Color(0xFF22C55E)
                            : Colors.white,
                      ),
                      if (!_completed)
                        AnimatedBuilder(
                          animation: _beamController,
                          builder: (_, _) => Positioned(
                            left: 14,
                            right: 14,
                            top: 18 + (_beamController.value * 180),
                            child: Container(
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: const Color(0xFF22C55E),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF22C55E)
                                        .withValues(alpha: 0.75),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_completed)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: DriverApp.logoGreen,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  s.t('Verified! Moving Next', 'உறுதி! அடுத்த நிலை'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // Top bar: Back, Title, Torch
            Positioned(
              top: 10,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.qr_code_scanner,
                            color: Color(0xFF4ADE80),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.mode == ScannerMode.plateLogin
                                  ? s.scanNumberPlate
                                  : '${s.scannerTitle} • ${widget.expectedVehicleNumber}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (DemoPresentation.enabled || widget.allowDemoFallback) ...[
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _triggerNoCameraDemo,
                      style: FilledButton.styleFrom(
                        backgroundColor: DriverApp.logoGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 38),
                      ),
                      icon: const Icon(Icons.play_arrow, size: 16),
                      label: Text(
                        widget.mode == ScannerMode.disposalVerify
                            ? s.t('Demo Photo', 'டெமோ படம்')
                            : s.t('Demo', 'டெமோ'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  if (!kIsWeb && hasPreview) ...[
                    const SizedBox(width: 6),
                    CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: TextButton(
                        onPressed: _toggleZoom,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(38, 38),
                        ),
                        child: Text(
                          _zoom2x ? '2x' : '1x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        onPressed: _toggleTorch,
                        icon: Icon(
                          _flashOn ? Icons.flash_on : Icons.flash_off,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Bottom Live Verification Panel
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: DriverApp.lightGreenBorder),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: DriverApp.lightGreenCard,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.shield_outlined,
                                  size: 15,
                                  color: DriverApp.logoGreen,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    widget.mode == ScannerMode.plateLogin
                                        ? s.t(
                                            'Live Plate OCR Scanner Active',
                                            'நேரடி நம்பர் பிளேட் ஸ்கேனர்',
                                          )
                                        : s.antiSpoofActive,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: DriverApp.logoGreen,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (widget.mode == ScannerMode.disposalVerify) ...[
                      _CheckRow(
                        label: s.t('Vehicle (Tanker ML)', 'வாகனம் (டேங்கர் ML)'),
                        ok: _latestResult?.vehicleRecognized ?? false,
                        detail: _latestResult == null
                            ? s.t('Scanning...', 'ஸ்கேன்...')
                            : _latestResult!.detectedLabels.take(2).join(', '),
                      ),
                      const SizedBox(height: 5),
                      _CheckRow(
                        label: s.t(
                          'Plate (${widget.expectedVehicleNumber})',
                          'பிளேட் (${widget.expectedVehicleNumber})',
                        ),
                        ok: _latestResult?.plateMatched ?? false,
                        detail: _latestPlateFound != null
                            ? _latestPlateFound!
                            : s.t('Looking for plate...', 'பிளேட் தேடுகிறது...'),
                      ),
                      const SizedBox(height: 5),
                      _CheckRow(
                        label: s.t(
                          'Live Motion & Anti-Spoof ($_verifiedStreak/$_requiredDisposalStreak)',
                          'நேரடி சரிபார்ப்பு ($_verifiedStreak/$_requiredDisposalStreak)',
                        ),
                        ok: _latestResult?.livenessPassed ?? false,
                        detail: _latestResult?.spoofReason ??
                            (_latestResult?.livenessPassed == true
                                ? s.t('Physical scene OK', 'நேரடி காட்சி சரி')
                                : s.t('Checking live feed...', 'சரிபார்க்கிறது...')),
                      ),
                    ] else ...[
                      Text(
                        _liveHint,
                        style: const TextStyle(
                          color: DriverApp.blackText,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.ok,
    required this.detail,
  });

  final String label;
  final bool ok;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 17,
          color: ok ? DriverApp.logoGreen : Colors.orange.shade800,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: DriverApp.blackText,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Flexible(
          child: Text(
            detail,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: ok ? DriverApp.logoGreen : DriverApp.subtleLabel,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ScannerBrackets extends StatelessWidget {
  const _ScannerBrackets({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BracketPainter(color),
      child: const SizedBox.expand(),
    );
  }
}

class _BracketPainter extends CustomPainter {
  const _BracketPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 28.0;
    final w = size.width;
    final h = size.height;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w, 0)
        ..lineTo(w, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h)
        ..lineTo(len, h),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w, h)
        ..lineTo(w, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _BracketPainter oldDelegate) =>
      oldDelegate.color != color;
}
