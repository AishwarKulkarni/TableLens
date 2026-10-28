import 'package:flutter/foundation.dart';

void triggerBrowserDownload({
  required List<int> bytes,
  required String filename,
  required String mimeType,
}) {
  debugPrint('UniversalFileDownloadAdapter: Downloaded $filename ($mimeType, ${bytes.length} bytes)');
}

