// Test suite for Seam 4: QrExportService & FileDownloadAdapter
import 'package:ar_menu/features/tables/domain/qr_standee_config.dart';
import 'package:ar_menu/features/tables/services/file_download_adapter.dart';
import 'package:ar_menu/features/tables/services/qr_export_service.dart';

class MockFileDownloadAdapter implements FileDownloadAdapter {
  String? downloadedFilename;
  String? downloadedMimeType;
  List<int>? downloadedBytes;
  int downloadCallCount = 0;

  @override
  Future<void> downloadFile({
    required List<int> bytes,
    required String filename,
    required String mimeType,
  }) async {
    downloadedBytes = bytes;
    downloadedFilename = filename;
    downloadedMimeType = mimeType;
    downloadCallCount++;
  }
}

Future<void> main() async {
  int passed = 0;
  int failed = 0;

  Future<void> test(String name, Future<void> Function() body) async {
    try {
      await body();
      print('  PASS: $name');
      passed++;
    } catch (e, st) {
      print('  FAIL: $name');
      print('    Error: $e');
      print('    $st');
      failed++;
    }
  }

  void expect(bool condition, String message) {
    if (!condition) {
      throw Exception('Assertion failed: $message');
    }
  }

  print('\n=== Running Seam 4: QrExportService Tests ===');

  await test('generates standard export filename based on venue slug and table number', () async {
    final config = QrStandeeConfig(
      venueName: 'Trattoria Bella',
      venueSlug: 'trattoria-bella',
      tableNumber: 4,
    );

    final filename = QrExportService.getExportFilename(config);
    expect(
      filename == 'tablelens_trattoria-bella_table_4_qr.png',
      'Expected tablelens_trattoria-bella_table_4_qr.png, got $filename',
    );
  });

  await test('computes layout sections for 1200x1800 300 DPI canvas without overlaps', () async {
    final config = QrStandeeConfig(
      venueName: 'Cafe Bistro',
      venueSlug: 'cafe-bistro',
      tableNumber: 2,
      widthPx: 1200,
      heightPx: 1800,
    );

    final layout = QrExportService.calculateLayout(config);

    // Verify header, venue title, table pill, QR container, CTA steps, and footer are ordered top-to-bottom
    expect(layout.headerRect.top >= 60, 'Header starts below top canvas margin');
    expect(layout.venueTitleRect.top > layout.headerRect.bottom, 'Venue title follows header');
    expect(layout.tablePillRect.top > layout.venueTitleRect.bottom, 'Table pill follows venue title');
    expect(layout.qrBoxRect.top > layout.tablePillRect.bottom, 'QR box follows table pill');
    expect(layout.ctaSectionRect.top > layout.qrBoxRect.bottom, 'CTA section follows QR box');
    expect(layout.footerRect.top > layout.ctaSectionRect.bottom, 'Footer follows CTA section');
    expect(layout.footerRect.bottom <= 1800, 'Footer stays within canvas bounds');
  });

  await test('triggers download adapter with PNG bytes and image/png MIME type', () async {
    final mockDownloader = MockFileDownloadAdapter();
    final exportService = QrExportService(downloader: mockDownloader);

    final config = QrStandeeConfig(
      venueName: 'Demo Kitchen',
      venueSlug: 'demo-kitchen',
      tableNumber: 1,
    );

    await exportService.downloadStandee(config);

    expect(mockDownloader.downloadCallCount == 1, 'downloader was called exactly once');
    expect(
      mockDownloader.downloadedFilename == 'tablelens_demo-kitchen_table_1_qr.png',
      'correct filename passed to downloader',
    );
    expect(
      mockDownloader.downloadedMimeType == 'image/png',
      'correct MIME type image/png passed to downloader',
    );
    expect(
      mockDownloader.downloadedBytes != null && mockDownloader.downloadedBytes!.isNotEmpty,
      'bytes payload is non-empty',
    );
  });

  print('\nSummary: $passed passed, $failed failed.');
  if (failed > 0) {
    throw Exception('Tests failed');
  }
}
