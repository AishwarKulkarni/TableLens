import 'package:flutter/foundation.dart';
import 'csv_download_adapter.dart';

CsvDownloadAdapter createDefaultCsvDownloadAdapter() => const StubCsvDownloadAdapter();

/// Default stub implementation of [CsvDownloadAdapter] for VM and test environments.
class StubCsvDownloadAdapter implements CsvDownloadAdapter {
  const StubCsvDownloadAdapter();

  @override
  Future<void> downloadCsv({
    required String csvContent,
    required String filename,
  }) async {
    debugPrint('StubCsvDownloadAdapter: Downloaded $filename (${csvContent.length} chars)');
  }
}
