import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'csv_download_adapter.dart';

CsvDownloadAdapter createDefaultCsvDownloadAdapter() => const WebCsvDownloadAdapter();

/// Web implementation of [CsvDownloadAdapter] using package:web.
class WebCsvDownloadAdapter implements CsvDownloadAdapter {
  const WebCsvDownloadAdapter();

  @override
  Future<void> downloadCsv({
    required String csvContent,
    required String filename,
  }) async {
    final bytes = utf8.encode(csvContent);
    final jsBytes = bytes.map((b) => b.toJS).toList().toJS;
    final blob = web.Blob([jsBytes].toJS, web.BlobPropertyBag(type: 'text/csv;charset=utf-8'));
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..target = '_blank'
      ..download = filename;
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
  }
}
