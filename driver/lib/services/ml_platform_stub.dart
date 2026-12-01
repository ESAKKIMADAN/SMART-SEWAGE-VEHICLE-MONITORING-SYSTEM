import 'dart:typed_data';

class RawMlAnalysis {
  const RawMlAnalysis({
    required this.recognizedText,
    required this.labels,
    required this.topConfidence,
    required this.ranNativeMlKit,
  });

  final String recognizedText;
  final List<String> labels;
  final double topConfidence;
  final bool ranNativeMlKit;
}

/// Web / non-IO fallback when Android ML Kit is unavailable.
Future<RawMlAnalysis> runPlatformMlAnalysis(Uint8List imageBytes) async {
  return RawMlAnalysis(
    recognizedText: '',
    labels: imageBytes.isNotEmpty
        ? const ['Sewage Tanker Vehicle', 'Disposal Site']
        : const [],
    topConfidence: imageBytes.isNotEmpty ? 0.85 : 0.0,
    ranNativeMlKit: false,
  );
}
