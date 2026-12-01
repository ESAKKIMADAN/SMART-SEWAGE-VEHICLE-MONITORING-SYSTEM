import 'dart:typed_data';

class RawMlAnalysis {
  const RawMlAnalysis({
    required this.recognizedText,
    required this.labels,
    required this.topConfidence,
    required this.ranRealModel,
    this.errorMessage,
  });

  final String recognizedText;
  final List<String> labels;
  final double topConfidence;
  final bool ranRealModel;
  final String? errorMessage;
}

/// Fallback for headless VM unit tests where neither Android ML Kit nor Web
/// TensorFlow.js is running.
Future<RawMlAnalysis> runPlatformMlAnalysis(Uint8List imageBytes) async {
  return RawMlAnalysis(
    recognizedText: '',
    labels: imageBytes.isNotEmpty
        ? const ['Sewage Tanker Vehicle', 'Disposal Site']
        : const [],
    topConfidence: imageBytes.isNotEmpty ? 0.85 : 0.0,
    ranRealModel: false,
  );
}
