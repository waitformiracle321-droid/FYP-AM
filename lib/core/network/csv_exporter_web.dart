import 'dart:convert';
import 'dart:html' as html;

Future<bool> saveCsv(String filename, String contents) async {
  final blob = html.Blob(
    [utf8.encode(contents)],
    'text/csv;charset=utf-8',
  );
  final url = html.Url.createObjectUrlFromBlob(blob);
  try {
    html.AnchorElement(href: url)
      ..download = filename
      ..click();
  } finally {
    html.Url.revokeObjectUrl(url);
  }
  return true;
}
