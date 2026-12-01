import 'dart:typed_data';

import '../models/vehicle_model.dart';
import 'ml_platform_stub.dart'
    if (dart.library.js_interop) 'ml_platform_web.dart'
    if (dart.library.io) 'ml_platform_mobile.dart' as platform_ml;

/// Result of ML + GPS verification on a live disposal photograph.
class MlVerificationResult {
  const MlVerificationResult({
    required this.vehicleRecognized,
    required this.plateMatched,
    required this.atDisposalLocation,
    required this.confidence,
    required this.detectedLabels,
    required this.summary,
  });

  final bool vehicleRecognized;
  final bool plateMatched;
  final bool atDisposalLocation;
  final double confidence;
  final List<String> detectedLabels;
  final String summary;

  bool get isFullyVerified => vehicleRecognized && atDisposalLocation;
}

/// On-device ML service for number-plate OCR scanning and sewage tanker
/// verification (Google ML Kit on Android/iOS, TensorFlow.js MobileNet on Web).
class VehicleMlService {
  VehicleMlService._();

  static final RegExp _tnPlatePattern = RegExp(
    r'\b([A-Z]{2})\s*-?\s*([0-9]{2})\s*-?\s*([A-Z]{1,2})\s*-?\s*([0-9]{4})\b',
  );

  /// Heavy truck / tanker / commercial vehicle classes accepted as sewage trucks.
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
    'commercial vehicle',
    'van',
    'crane',
  ];

  /// Two-wheelers, passenger cars, and non-vehicle objects explicitly rejected.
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
    'racer',
    'cab',
    'taxi',
    'person',
    'cat',
    'dog',
    'laptop',
    'monitor',
    'screen',
    'cellular telephone',
    'phone',
    'coffee',
    'cup',
    'chair',
    'table',
    'desk',
  ];

  /// Scans an image for an Indian vehicle number plate (e.g., TN-19-SV-1042).
  static Future<String?> scanNumberPlate(
    Uint8List imageBytes, {
    String? fallbackText,
  }) async {
    if (imageBytes.isEmpty) return null;
    final analysis = await platform_ml.runPlatformMlAnalysis(imageBytes);
    final source = analysis.recognizedText.isNotEmpty
        ? analysis.recognizedText
        : (fallbackText ?? '');
    return extractPlateFromText(source);
  }

  /// Extracts a formatted plate like `TN-19-SV-1042` from OCR or raw text.
  static String? extractPlateFromText(String rawText) {
    final normalized = rawText.toUpperCase().replaceAll('\n', ' ');
    final match = _tnPlatePattern.firstMatch(normalized);
    if (match == null) return null;
    return '${match.group(1)}-${match.group(2)}-${match.group(3)}-${match.group(4)}';
  }

  /// Evaluates raw ML labels to distinguish a sewage tanker/truck from bikes,
  /// cars, or unrelated objects.
  static bool isSewageTruckLabels(
    List<String> labels, {
    bool plateMatched = false,
  }) {
    if (plateMatched) return true;

    bool hasRejected = false;
    bool hasAccepted = false;

    for (final raw in labels) {
      final lower = raw.toLowerCase();
      if (_rejectedNonTankerKeywords.any(lower.contains)) {
        hasRejected = true;
      }
      if (_acceptedTruckKeywords.any(lower.contains)) {
        hasAccepted = true;
      }
    }

    if (hasAccepted) return true;
    if (hasRejected) return false;
    return false;
  }

  /// Runs ML recognition on a live disposal photo to confirm:
  /// 1) A heavy/sewage truck is recognized (rejecting bikes, cars, random photos),
  /// 2) Whether the vehicle's registration plate is readable, and
  /// 3) GPS confirms the driver is inside the assigned disposal geofence.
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
        atDisposalLocation: isInsideDisposalGeofence,
        confidence: 0,
        detectedLabels: const [],
        summary: 'Empty photo cannot be verified.',
      );
    }

    final analysis = await platform_ml.runPlatformMlAnalysis(imageBytes);
    if (analysis.errorMessage != null) {
      return MlVerificationResult(
        vehicleRecognized: false,
        plateMatched: false,
        atDisposalLocation: isInsideDisposalGeofence,
        confidence: 0,
        detectedLabels: const [],
        summary: analysis.errorMessage!,
      );
    }

    final extractedPlate = extractPlateFromText(analysis.recognizedText);
    final expectedNorm = VehicleModel.normalizePlate(expectedVehicleNumber);
    final plateMatched = extractedPlate != null &&
        VehicleModel.normalizePlate(extractedPlate) == expectedNorm;

    final bool vehicleRecognized;
    if (analysis.ranRealModel) {
      vehicleRecognized = isSewageTruckLabels(
        analysis.labels,
        plateMatched: plateMatched,
      );
    } else {
      vehicleRecognized = imageBytes.length >= 8 &&
          isSewageTruckLabels(analysis.labels, plateMatched: plateMatched);
    }

    final labels = analysis.labels.isEmpty
        ? const ['Unrecognized Object']
        : analysis.labels;
    final detectedText = labels.take(3).join(', ');

    final summary = !vehicleRecognized
        ? 'Not a sewage vehicle. ML detected: $detectedText. Capture the sewage tanker truck.'
        : !isInsideDisposalGeofence
            ? 'Sewage vehicle recognized ($detectedText), but GPS is outside $disposalSiteName.'
            : 'Verified: Sewage vehicle ($detectedText) & $disposalSiteName confirmed.';

    return MlVerificationResult(
      vehicleRecognized: vehicleRecognized,
      plateMatched: plateMatched,
      atDisposalLocation: isInsideDisposalGeofence,
      confidence: analysis.topConfidence,
      detectedLabels: labels,
      summary: summary,
    );
  }
}
