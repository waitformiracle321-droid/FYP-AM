import 'csv_exporter_stub.dart'
    if (dart.library.html) 'csv_exporter_web.dart' as implementation;

Future<bool> saveCsv(String filename, String contents) =>
    implementation.saveCsv(filename, contents);
