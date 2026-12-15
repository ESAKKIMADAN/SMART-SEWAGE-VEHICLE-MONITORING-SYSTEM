import 'package:camera/camera.dart' show XFile;

/// Fallback for platforms with no OCR (headless tests). Returns no text, so
/// the guard simply types the number.
Future<String> readPlateText(XFile file) async => '';
