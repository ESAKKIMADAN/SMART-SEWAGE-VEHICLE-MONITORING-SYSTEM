import 'dart:typed_data';

import 'package:camera/camera.dart';

class RawMlAnalysis {
  const RawMlAnalysis({
    required this.recognizedText,
    required this.labels,
    required this.topConfidence,
    required this.ranRealModel,
    this.livenessPassed = true,
    this.motionScore = 0.08,
    this.spoofReason,
    this.errorMessage,
  });

  final String recognizedText;
  final List<String> labels;
  final double topConfidence;
  final bool ranRealModel;
  final bool livenessPassed;
  final double motionScore;
  final String? spoofReason;
  final String? errorMessage;
}

/// Resets multi-frame live camera liveness state when starting a new scan.
void resetPlatformScannerLiveness() {}

/// Fast OCR-only scan for Login number plate scanning.
Future<String> runPlatformTextScan(Uint8List imageBytes) async {
  return imageBytes.isNotEmpty ? 'TN-19-SV-1042' : '';
}

/// Live stream OCR scan (used on mobile via CameraImage).
Future<String> scanTextFromCameraImage(
  CameraImage image,
  int sensorOrientation,
) async =>
    '';

/// Live stream ML + OCR + Anti-Spoof analysis (used on mobile via CameraImage).
Future<RawMlAnalysis?> analyzeCameraImage(
  CameraImage image,
  int sensorOrientation,
) async =>
    null;

/// Fallback for headless VM unit tests where neither Android ML Kit nor Web
/// TensorFlow.js is running.
Future<RawMlAnalysis> runPlatformMlAnalysis(Uint8List imageBytes) async {
  return RawMlAnalysis(
    recognizedText: imageBytes.isNotEmpty ? 'TN-19-SV-1042' : '',
    labels: imageBytes.isNotEmpty
        ? const ['Sewage Tanker Vehicle', 'Heavy Truck']
        : const [],
    topConfidence: imageBytes.isNotEmpty ? 0.85 : 0.0,
    ranRealModel: false,
    livenessPassed: imageBytes.length >= 8,
    motionScore: 0.08,
  );
}
