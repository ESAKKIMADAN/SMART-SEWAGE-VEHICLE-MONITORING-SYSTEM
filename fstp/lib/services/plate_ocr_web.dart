import 'dart:js_interop';

import 'package:camera/camera.dart' show XFile;

@JS('fstpReadPlate')
external JSPromise<JSString> _jsReadPlate(JSUint8Array bytes);

/// Browser / PWA OCR with Tesseract.js (see `web/plate_ocr.js`).
Future<String> readPlateText(XFile file) async {
  try {
    final bytes = await file.readAsBytes();
    final result = await _jsReadPlate(bytes.toJS).toDart;
    return result.toDart;
  } catch (_) {
    return '';
  }
}
