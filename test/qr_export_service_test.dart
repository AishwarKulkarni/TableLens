// Test suite for Seam 2: QrExportService & FileDownloadAdapter
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  group('Seam 2: QrExportService Tests', () {
    test('generates standard export filename based on venue slug and table number', () {
      final config = QrStandeeConfig(
        venueName: 'Trattoria Bella',
        venueSlug: 'trattoria-bella',
        tableNumber: 4,
      );

      final filename = QrExportService.getExportFilename(config);
      expect(filename, 'tablelens_trattoria-bella_table_4_qr.png');
    });

    test('generates standard batch PDF export filename', () {
      final filename = QrExportService.getBatchPdfFilename('trattoria-bella');
      expect(filename, 'tablelens_trattoria-bella_all_tables_qr.pdf');
    });

    test('computes layout sections for 1200x1800 300 DPI canvas without overlaps', () {
      final config = QrStandeeConfig(
        venueName: 'Cafe Bistro',
        venueSlug: 'cafe-bistro',
        tableNumber: 2,
        widthPx: 1200,
        heightPx: 1800,
      );

      final layout = QrExportService.calculateLayout(config);

      // Verify header, venue title, table pill, QR container, CTA steps, and footer are ordered top-to-bottom
      expect(layout.headerRect.top, greaterThanOrEqualTo(60));
      expect(layout.venueTitleRect.top, greaterThan(layout.headerRect.bottom));
      expect(layout.tablePillRect.top, greaterThan(layout.venueTitleRect.bottom));
      expect(layout.qrBoxRect.top, greaterThan(layout.tablePillRect.bottom));
      expect(layout.ctaSectionRect.top, greaterThan(layout.qrBoxRect.bottom));
      expect(layout.footerRect.top, greaterThan(layout.ctaSectionRect.bottom));
      expect(layout.footerRect.bottom, lessThanOrEqualTo(1800));
    });

    test('triggers download adapter with PNG bytes and image/png MIME type', () async {
      final mockDownloader = MockFileDownloadAdapter();
      final exportService = QrExportService(downloader: mockDownloader);

      final config = QrStandeeConfig(
        venueName: 'Demo Kitchen',
        venueSlug: 'demo-kitchen',
        tableNumber: 1,
      );

      await exportService.downloadStandee(config);

      expect(mockDownloader.downloadCallCount, 1);
      expect(mockDownloader.downloadedFilename, 'tablelens_demo-kitchen_table_1_qr.png');
      expect(mockDownloader.downloadedMimeType, 'image/png');
      expect(mockDownloader.downloadedBytes, isNotNull);
      expect(mockDownloader.downloadedBytes!.isNotEmpty, isTrue);
    });

    test('generateStandeePngBytes returns valid PNG header bytes', () async {
      final mockDownloader = MockFileDownloadAdapter();
      final exportService = QrExportService(downloader: mockDownloader);

      final config = QrStandeeConfig(
        venueName: 'Demo Kitchen',
        venueSlug: 'demo-kitchen',
        tableNumber: 1,
      );

      final bytes = await exportService.generateStandeePngBytes(config);
      expect(bytes.length, greaterThanOrEqualTo(8));
      // Check PNG signature [137, 80, 78, 71, 13, 10, 26, 10]
      expect(bytes.sublist(0, 4), [137, 80, 78, 71]);
    });

    test('generateBatchPdfBytes generates valid PDF bytes formatted in A4 2x2 grid', () async {
      final mockDownloader = MockFileDownloadAdapter();
      final exportService = QrExportService(downloader: mockDownloader);

      final configs = [
        for (int i = 1; i <= 5; i++)
          QrStandeeConfig(
            venueName: 'Demo Kitchen',
            venueSlug: 'demo-kitchen',
            tableNumber: i,
          ),
      ];

      final pdfBytes = await exportService.generateBatchPdfBytes(configs: configs);
      expect(pdfBytes.isNotEmpty, isTrue);
      // PDF header starts with %PDF- (0x25, 0x50, 0x44, 0x46, 0x2D)
      final headerStr = String.fromCharCodes(pdfBytes.take(5));
      expect(headerStr, '%PDF-');
    });

    test('downloadBatchPdf triggers downloader with application/pdf and standardized filename', () async {
      final mockDownloader = MockFileDownloadAdapter();
      final exportService = QrExportService(downloader: mockDownloader);

      final configs = [
        QrStandeeConfig(
          venueName: 'Demo Kitchen',
          venueSlug: 'demo-kitchen',
          tableNumber: 1,
        ),
        QrStandeeConfig(
          venueName: 'Demo Kitchen',
          venueSlug: 'demo-kitchen',
          tableNumber: 2,
        ),
      ];

      await exportService.downloadBatchPdf(configs: configs, venueSlug: 'demo-kitchen');

      expect(mockDownloader.downloadCallCount, 1);
      expect(mockDownloader.downloadedFilename, 'tablelens_demo-kitchen_all_tables_qr.pdf');
      expect(mockDownloader.downloadedMimeType, 'application/pdf');
      expect(mockDownloader.downloadedBytes, isNotNull);
      expect(mockDownloader.downloadedBytes!.isNotEmpty, isTrue);
    });
  });
}
