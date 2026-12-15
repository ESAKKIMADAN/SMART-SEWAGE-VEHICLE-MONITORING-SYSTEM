import 'package:camera/camera.dart' show XFile;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

TextRecognizer? _recognizer;

/// On-device OCR with Google ML Kit (Android APK).
Future<String> readPlateText(XFile file) async {
  try {
    final recognizer = _recognizer ??=
        TextRecognizer(script: TextRecognitionScript.latin);
    final result =
        await recognizer.processImage(InputImage.fromFilePath(file.path));
    return result.text;
  } catch (_) {
    return '';
  }
}
