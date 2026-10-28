/// Abstract contract for triggering file downloads across Flutter Web and Native platforms.
abstract class FileDownloadAdapter {
  /// Initiates a client download of [bytes] with the specified [filename] and [mimeType].
  Future<void> downloadFile({
    required List<int> bytes,
    required String filename,
    required String mimeType,
  });
}

