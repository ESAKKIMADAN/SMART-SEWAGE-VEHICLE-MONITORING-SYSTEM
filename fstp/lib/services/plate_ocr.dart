/// Reads text from a captured number-plate photo.
///
/// * Android / iOS : Google ML Kit text recognition (on-device).
/// * Web / PWA     : Tesseract.js loaded in `web/index.html` (needs internet
///                   the first time to fetch the language data).
///
/// It only returns RAW text. The guard always checks and can correct the
/// number, or type it by hand when the plate is blurred or dirty.
export 'plate_ocr_stub.dart'
    if (dart.library.js_interop) 'plate_ocr_web.dart'
    if (dart.library.io) 'plate_ocr_mobile.dart';
