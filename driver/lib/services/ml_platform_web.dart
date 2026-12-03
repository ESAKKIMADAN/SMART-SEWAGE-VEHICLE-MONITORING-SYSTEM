import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:camera/camera.dart';

import 'ml_platform_stub.dart' show RawMlAnalysis;

@JS('classifyVehicleImage')
external JSPromise<JSString> _jsClassifyVehicleImage(JSUint8Array imageBytes);

@JS('resetScannerLiveness')
external void _jsResetScannerLiveness();

void resetPlatformScannerLiveness() {
  try {
    _jsResetScannerLiveness();
  } catch (_) {}
}

/// Web OCR-only scan delegating to the live ML/OCR pipeline.
Future<String> runPlatformTextScan(Uint8List imageBytes) async {
  final res = await runPlatformMlAnalysis(imageBytes);
  return res.recognizedText;
}

/// Web uses takePicture + classifyVehicleImage instead of CameraImage streams.
Future<String> scanTextFromCameraImage(
  CameraImage image,
  int sensorOrientation,
) async =>
    '';

Future<RawMlAnalysis?> analyzeCameraImage(
  CameraImage image,
  int sensorOrientation,
) async =>
    null;

/// Web implementation using TensorFlow.js MobileNet, Tesseract.js OCR, and
/// canvas anti-spoofing (motion/parallax, glare, and Moire detection) via `web/ml_helper.js`.
Future<RawMlAnalysis> runPlatformMlAnalysis(Uint8List imageBytes) async {
  try {
    final jsonStr = (await _jsClassifyVehicleImage(imageBytes.toJS).toDart).toDart;
    final parsed = Map<String, dynamic>.from(jsonDecode(jsonStr) as Map);
    final ok = parsed['ok'] as bool? ?? false;
    final preds = (parsed['predictions'] as List<dynamic>? ?? const []);
    final recognizedText = (parsed['recognizedText'] as String? ?? '').trim();
    final livenessPassed = parsed['livenessPassed'] as bool? ?? false;
    final motionScore = (parsed['motionScore'] as num?)?.toDouble() ?? 0.0;
    final spoofReason = parsed['spoofReason'] as String?;

    if (!ok || preds.isEmpty) {
      return RawMlAnalysis(
        recognizedText: recognizedText,
        labels: const [],
        topConfidence: 0,
        ranRealModel: true,
        livenessPassed: false,
        motionScore: motionScore,
        spoofReason: spoofReason,
        errorMessage:
            parsed['error'] as String? ?? 'ML model could not classify live frame.',
      );
    }

    final labels = <String>[];
    double topConf = 0;
    for (final item in preds) {
      final map = Map<String, dynamic>.from(item as Map);
      final name = (map['className'] as String? ?? '').trim();
      final prob = (map['probability'] as num?)?.toDouble() ?? 0;
      if (prob > topConf) topConf = prob;
      if (name.isNotEmpty) {
        labels.add('$name (${(prob * 100).round()}%)');
      }
    }

    return RawMlAnalysis(
      recognizedText: recognizedText,
      labels: labels,
      topConfidence: topConf,
      ranRealModel: true,
      livenessPassed: livenessPassed,
      motionScore: motionScore,
      spoofReason: spoofReason,
    );
  } catch (e) {
    return RawMlAnalysis(
      recognizedText: '',
      labels: const [],
      topConfidence: 0,
      ranRealModel: true,
      livenessPassed: false,
      errorMessage: 'Web ML classification failed: $e',
    );
  }
}
