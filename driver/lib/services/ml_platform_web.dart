import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'ml_platform_stub.dart' show RawMlAnalysis;

@JS('classifyVehicleImage')
external JSPromise<JSString> _jsClassifyVehicleImage(JSUint8Array imageBytes);

/// Web implementation using TensorFlow.js MobileNet via `web/ml_helper.js`.
Future<RawMlAnalysis> runPlatformMlAnalysis(Uint8List imageBytes) async {
  try {
    final jsonStr = (await _jsClassifyVehicleImage(imageBytes.toJS).toDart).toDart;
    final parsed = Map<String, dynamic>.from(jsonDecode(jsonStr) as Map);
    final ok = parsed['ok'] as bool? ?? false;
    final preds = (parsed['predictions'] as List<dynamic>? ?? const []);

    if (!ok || preds.isEmpty) {
      return RawMlAnalysis(
        recognizedText: '',
        labels: const [],
        topConfidence: 0,
        ranRealModel: true,
        errorMessage: parsed['error'] as String? ?? 'ML model could not classify photo.',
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
      recognizedText: '',
      labels: labels,
      topConfidence: topConf,
      ranRealModel: true,
    );
  } catch (e) {
    return RawMlAnalysis(
      recognizedText: '',
      labels: const [],
      topConfidence: 0,
      ranRealModel: true,
      errorMessage: 'Web ML classification failed: $e',
    );
  }
}
