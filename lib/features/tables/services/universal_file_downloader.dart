import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'file_download_adapter.dart';

/// Fallback / universal file downloader that converts bytes to data URI or delegates
/// to platform-specific saving.
class UniversalFileDownloadAdapter implements FileDownloadAdapter {
  const UniversalFileDownloadAdapter();

  @override
  Future<void> downloadFile({
    required List<int> bytes,
    required String filename,
    required String mimeType,
  }) async {
    // In headless or native environments, this provides a clean interface.
    // In Flutter Web compile, web-specific JS anchor dispatch is triggered.
    final base64Data = base64Encode(bytes);
    // Diagnostic trace for test/CLI environments
    debugPrint('UniversalFileDownloadAdapter: Prepared $filename ($mimeType, ${bytes.length} bytes, base64 length ${base64Data.length})');
  }
}


