import 'csv_download_adapter_stub.dart'
    if (dart.library.html) 'csv_download_adapter_web.dart';

/// Abstract contract for triggering CSV file downloads across Web, VM, and test environments.
abstract class CsvDownloadAdapter {
  Future<void> downloadCsv({
    required String csvContent,
    required String filename,
  });

  factory CsvDownloadAdapter.defaultAdapter() => createDefaultCsvDownloadAdapter();
}

/// Recorded download entry for verification in unit and widget tests.
class DownloadRecord {
  final String content;
  final String filename;
  final DateTime timestamp;

  const DownloadRecord({
    required this.content,
    required this.filename,
    required this.timestamp,
  });
}

/// In-memory implementation of [CsvDownloadAdapter] for testing.
class MemoryCsvDownloadAdapter implements CsvDownloadAdapter {
  final List<DownloadRecord> _history = [];

  List<DownloadRecord> get downloadHistory => List.unmodifiable(_history);
  String? get lastDownloadedContent => _history.isNotEmpty ? _history.last.content : null;
  String? get lastDownloadedFilename => _history.isNotEmpty ? _history.last.filename : null;

  void clear() => _history.clear();

  @override
  Future<void> downloadCsv({
    required String csvContent,
    required String filename,
  }) async {
    _history.add(DownloadRecord(
      content: csvContent,
      filename: filename,
      timestamp: DateTime.now(),
    ));
  }
}
