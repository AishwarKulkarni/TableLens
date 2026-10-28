import 'file_download_adapter.dart';
import 'universal_file_downloader_stub.dart'
    if (dart.library.html) 'universal_file_downloader_web.dart';

/// Fallback / universal file downloader that triggers actual browser anchor download on Web
/// and safe diagnostic logging in headless/test environments.
class UniversalFileDownloadAdapter implements FileDownloadAdapter {
  const UniversalFileDownloadAdapter();

  @override
  Future<void> downloadFile({
    required List<int> bytes,
    required String filename,
    required String mimeType,
  }) async {
    triggerBrowserDownload(
      bytes: bytes,
      filename: filename,
      mimeType: mimeType,
    );
  }
}
