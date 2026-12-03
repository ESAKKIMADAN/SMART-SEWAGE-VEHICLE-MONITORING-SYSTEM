import 'dart:typed_data';

import 'package:camera/camera.dart';

import '../models/vehicle_model.dart';
import 'ml_platform_stub.dart' show RawMlAnalysis;
import 'ml_platform_stub.dart'
    if (dart.library.js_interop) 'ml_platform_web.dart'
    if (dart.library.io) 'ml_platform_mobile.dart' as platform_ml;

/// Result of strict ML + OCR + Anti-Spoofing + GPS verification from live scanner.
class MlVerificationResult {
  const MlVerificationResult({
    required this.vehicleRecognized,
    required this.plateMatched,
    required this.atDisposalLocation,
    required this.confidence,
    required this.detectedLabels,
    required this.summary,
    this.livenessPassed = true,
    this.detectedPlate,
    this.spoofReason,
  });

  final bool vehicleRecognized;
  final bool plateMatched;
  final bool livenessPassed;
  final bool atDisposalLocation;
  final double confidence;
  final List<String> detectedLabels;
  final String? detectedPlate;
  final String? spoofReason;
  final String summary;

  bool get isFullyVerified =>
      vehicleRecognized && plateMatched && livenessPassed && atDisposalLocation;
}

/// On-device ML service for live camera number-plate OCR, sewage tanker
/// verification, and mobile-screen / paper-photo anti-spoof detection.
class VehicleMlService {
  VehicleMlService._();

  static final RegExp _tnPlatePattern = RegExp(
    r'([A-Z]{2})[^A-Z0-9]{0,3}([0-9]{2})[^A-Z0-9]{0,3}([A-Z]{1,2})[^A-Z0-9]{0,3}([0-9]{4})',
  );

  static const Set<String> _indianStateCodes = {
    'AN', 'AP', 'AR', 'AS', 'BR', 'CG', 'CH', 'DD', 'DL', 'DN', 'GA', 'GJ',
    'HP', 'HR', 'JH', 'JK', 'KA', 'KL', 'LA', 'LD', 'MH', 'ML', 'MN', 'MP',
    'MZ', 'NL', 'OD', 'OR', 'PB', 'PY', 'RJ', 'SK', 'TN', 'TR', 'TS', 'UK',
    'UP', 'UT', 'WB',
  };

  /// Heavy truck / tanker / commercial vehicle classes accepted unconditionally.
  static const List<String> _acceptedTruckKeywords = [
    'garbage truck',
    'trash truck',
    'dump truck',
    'trailer truck',
    'tow truck',
    'fire engine',
    'fire truck',
    'moving van',
    'tanker',
    'lorry',
    'truck',
    'tractor',
    'water tower',
    'storage tank',
    'sewage tanker vehicle',
    'heavy truck',
    'commercial vehicle',
    'van',
    'crane',
  ];

  /// Broad vehicle classes emitted by Google ML Kit ImageLabeler on Android/iOS;
  /// accepted only when no passenger car, bike, person, or spoof object appears.
  static const List<String> _generalVehicleKeywords = [
    'vehicle',
    'land vehicle',
    'motor vehicle',
    'transport',
    'mode of transport',
  ];

  /// Phone screens, paper photos, monitors, and non-tanker vehicles rejected immediately.
  static const List<String> _spoofScreenOrPaperKeywords = [
    'cellular telephone',
    'mobile phone',
    'smartphone',
    'telephone',
    'iphone',
    'monitor',
    'screen',
    'television',
    'laptop',
    'desktop computer',
    'notebook',
    'tablet',
    'ipad',
    'book jacket',
    'comic book',
    'book',
    'paper',
    'poster',
    'envelope',
    'menu',
    'web site',
    'website',
    'picture frame',
    'oscilloscope',
  ];

  static const List<String> _rejectedNonTankerKeywords = [
    'motorcycle',
    'motorbike',
    'motor scooter',
    'scooter',
    'moped',
    'bicycle',
    'mountain bike',
    'tricycle',
    'unicycle',
    'bike',
    'sports car',
    'convertible',
    'sedan',
    'hatchback',
    'racer',
    'cab',
    'taxi',
    'car',
    'person',
    'cat',
    'dog',
    'coffee',
    'cup',
    'chair',
    'table',
    'desk',
  ];

  /// Resets live scanner multi-frame liveness state.
  static void resetScannerSession() => platform_ml.resetPlatformScannerLiveness();

  /// Real-time in-memory Login OCR scan from a live CameraImage stream.
  static Future<({String? plate, String rawText})> scanPlateFromCameraImage(
    CameraImage image,
    int sensorOrientation,
  ) async {
    final recognizedText = await platform_ml.scanTextFromCameraImage(
      image,
      sensorOrientation,
    );
    return (
      plate: extractPlateFromText(recognizedText),
      rawText: recognizedText.trim(),
    );
  }

  /// Real-time in-memory Disposal ML + OCR + Anti-Spoof verification from CameraImage.
  static Future<MlVerificationResult?> verifyDisposalCameraImage({
    required CameraImage image,
    required int sensorOrientation,
    required String expectedVehicleNumber,
    required bool isInsideDisposalGeofence,
    required String disposalSiteName,
  }) async {
    final analysis = await platform_ml.analyzeCameraImage(
      image,
      sensorOrientation,
    );
    if (analysis == null) return null;
    return evaluateAnalysis(
      analysis: analysis,
      expectedVehicleNumber: expectedVehicleNumber,
      isInsideDisposalGeofence: isInsideDisposalGeofence,
      disposalSiteName: disposalSiteName,
    );
  }

  /// Fast live OCR plate scan for Login screen (runs TextRecognizer directly
  /// without false-rejecting close-up plate frames as "poster"/"paper").
  static Future<({String? plate, String rawText})> scanPlateWithRaw(
    Uint8List imageBytes, {
    String? fallbackText,
  }) async {
    if (imageBytes.isEmpty) return (plate: null, rawText: '');
    final recognizedText = await platform_ml.runPlatformTextScan(imageBytes);
    final source =
        recognizedText.isNotEmpty ? recognizedText : (fallbackText ?? '');
    return (plate: extractPlateFromText(source), rawText: recognizedText.trim());
  }

  /// Scans an image for an Indian vehicle number plate (e.g., TN-19-SV-1042).
  static Future<String?> scanNumberPlate(
    Uint8List imageBytes, {
    String? fallbackText,
  }) async {
    final res = await scanPlateWithRaw(imageBytes, fallbackText: fallbackText);
    return res.plate;
  }

  static String _toLetters(String s) => s
      .replaceAll('0', 'O')
      .replaceAll('1', 'I')
      .replaceAll('5', 'S')
      .replaceAll('8', 'B')
      .replaceAll('2', 'Z')
      .replaceAll('6', 'G');

  static String _toDigits(String s) => s
      .replaceAll('O', '0')
      .replaceAll('Q', '0')
      .replaceAll('D', '0')
      .replaceAll('I', '1')
      .replaceAll('L', '1')
      .replaceAll('Z', '2')
      .replaceAll('S', '5')
      .replaceAll('G', '6')
      .replaceAll('B', '8');

  static String? _extractSingleTextCandidate(String text) {
    final normalized = text.toUpperCase().replaceAll(RegExp(r'[\r\n]+'), ' ');
    final match = _tnPlatePattern.firstMatch(normalized);
    if (match != null) {
      return '${match.group(1)}-${match.group(2)}-${match.group(3)}-${match.group(4)}';
    }

    final compact = normalized.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (compact.length < 9) return null;

    for (var i = 0; i <= compact.length - 9; i++) {
      for (final len in [10, 9]) {
        if (i + len > compact.length) continue;
        final chunk = compact.substring(i, i + len);
        final state = _toLetters(chunk.substring(0, 2));
        if (!_indianStateCodes.contains(state)) continue;
        final rto = _toDigits(chunk.substring(2, 4));
        final series = _toLetters(chunk.substring(4, len - 4));
        final numPart = _toDigits(chunk.substring(len - 4));
        if (RegExp(r'^[0-9]{2}$').hasMatch(rto) &&
            RegExp(r'^[A-Z]{1,2}$').hasMatch(series) &&
            RegExp(r'^[0-9]{4}$').hasMatch(numPart)) {
          return '$state-$rto-$series-$numPart';
        }
      }
    }
    return null;
  }

  /// Extracts a formatted Indian plate like `TN-19-SV-1042` from OCR or raw
  /// text, scanning single lines, adjacent two-line pairs, and compacted text.
  static String? extractPlateFromText(String rawText) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    for (final line in lines) {
      final hit = _extractSingleTextCandidate(line);
      if (hit != null) return hit;
    }
    for (var i = 0; i < lines.length - 1; i++) {
      final hit = _extractSingleTextCandidate('${lines[i]} ${lines[i + 1]}');
      if (hit != null) return hit;
    }
    return _extractSingleTextCandidate(rawText);
  }

  /// Returns an anti-spoof label warning if a phone screen, monitor, or printed paper is detected.
  static String? detectSpoofLabel(List<String> labels) {
    for (final raw in labels) {
      final lower = raw.toLowerCase();
      for (final kw in _spoofScreenOrPaperKeywords) {
        if (lower.contains(kw)) {
          return 'Screen or paper photo detected ($kw). Scan the actual vehicle outdoors.';
        }
      }
    }
    return null;
  }

  /// Strictly evaluates raw ML labels to confirm a heavy truck / tanker and reject
  /// phones, monitors, printed paper, bikes, or cars. Never bypasses on plate alone!
  static bool isSewageTruckLabels(List<String> labels) {
    if (detectSpoofLabel(labels) != null) return false;

    bool hasRejected = false;
    bool hasExplicitTruck = false;
    bool hasGeneralVehicle = false;

    for (final raw in labels) {
      final lower = raw.toLowerCase();
      if (_rejectedNonTankerKeywords.any((kw) => RegExp('\\b$kw\\b').hasMatch(lower))) {
        hasRejected = true;
      }
      if (_acceptedTruckKeywords.any(lower.contains)) {
        hasExplicitTruck = true;
      }
      if (_generalVehicleKeywords.any(lower.contains)) {
        hasGeneralVehicle = true;
      }
    }

    if (hasExplicitTruck) return true;
    if (hasRejected) return false;
    return hasGeneralVehicle;
  }

  /// Evaluates a raw platform analysis output against strict anti-cheat rules.
  static MlVerificationResult evaluateAnalysis({
    required RawMlAnalysis analysis,
    required String expectedVehicleNumber,
    required bool isInsideDisposalGeofence,
    required String disposalSiteName,
  }) {
    if (analysis.errorMessage != null) {
      return MlVerificationResult(
        vehicleRecognized: false,
        plateMatched: false,
        livenessPassed: false,
        atDisposalLocation: isInsideDisposalGeofence,
        confidence: 0,
        detectedLabels: const [],
        spoofReason: analysis.spoofReason ?? analysis.errorMessage,
        summary: analysis.errorMessage!,
      );
    }

    final labels = analysis.labels.isEmpty
        ? const ['Unrecognized Object']
        : analysis.labels;
    final labelSpoof = detectSpoofLabel(labels);
    final spoofReason = analysis.spoofReason ?? labelSpoof;
    final livenessPassed = analysis.livenessPassed && labelSpoof == null;

    final extractedPlate = extractPlateFromText(analysis.recognizedText);
    final expectedNorm = VehicleModel.normalizePlate(expectedVehicleNumber);
    final plateMatched = extractedPlate != null &&
        VehicleModel.normalizePlate(extractedPlate) == expectedNorm;

    final vehicleRecognized = livenessPassed && isSewageTruckLabels(labels);
    final detectedText = labels.take(3).join(', ');

    final String summary;
    if (!livenessPassed && spoofReason != null) {
      summary = 'Anti-Spoof Blocked: $spoofReason';
    } else if (!vehicleRecognized) {
      summary =
          'Not a sewage tanker. ML detected: $detectedText. Point camera at the sewage vehicle.';
    } else if (!plateMatched) {
      summary = extractedPlate == null
          ? 'Sewage truck detected, waiting to read plate $expectedVehicleNumber.'
          : 'Plate mismatch: read $extractedPlate, expected $expectedVehicleNumber.';
    } else if (!isInsideDisposalGeofence) {
      summary =
          'Vehicle & plate $expectedVehicleNumber matched, but GPS is outside $disposalSiteName.';
    } else {
      summary =
          'Verified: Tanker & Plate $expectedVehicleNumber matched live at $disposalSiteName.';
    }

    return MlVerificationResult(
      vehicleRecognized: vehicleRecognized,
      plateMatched: plateMatched,
      livenessPassed: livenessPassed,
      atDisposalLocation: isInsideDisposalGeofence,
      confidence: analysis.topConfidence,
      detectedLabels: labels,
      detectedPlate: extractedPlate,
      spoofReason: spoofReason,
      summary: summary,
    );
  }

  /// Runs live ML recognition + OCR + Anti-Spoof verification on a captured frame.
  static Future<MlVerificationResult> verifyDisposalPhoto({
    required Uint8List imageBytes,
    required String expectedVehicleNumber,
    required bool isInsideDisposalGeofence,
    required String disposalSiteName,
  }) async {
    if (imageBytes.isEmpty) {
      return MlVerificationResult(
        vehicleRecognized: false,
        plateMatched: false,
        livenessPassed: false,
        atDisposalLocation: isInsideDisposalGeofence,
        confidence: 0,
        detectedLabels: const [],
        spoofReason: 'Empty camera frame.',
        summary: 'Empty camera frame cannot be verified.',
      );
    }

    final analysis = await platform_ml.runPlatformMlAnalysis(imageBytes);
    return evaluateAnalysis(
      analysis: analysis,
      expectedVehicleNumber: expectedVehicleNumber,
      isInsideDisposalGeofence: isInsideDisposalGeofence,
      disposalSiteName: disposalSiteName,
    );
  }
}
