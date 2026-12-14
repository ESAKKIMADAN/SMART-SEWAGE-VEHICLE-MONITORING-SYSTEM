import 'file_export_stub.dart'
    if (dart.library.html) 'file_export_web.dart' as implementation;

void downloadCsv(String filename, String contents) {
  implementation.downloadCsv(filename, contents);
}
