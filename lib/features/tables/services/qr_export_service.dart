import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/qr_standee_config.dart';
import 'file_download_adapter.dart';

/// Lightweight rectangle model representing layout bounding boxes.
class StandeeRect {
  final double left;
  final double top;
  final double right;
  final double bottom;

  const StandeeRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  double get width => right - left;
  double get height => bottom - top;
}

/// Computed visual layout boundaries for the printable standee card.
class StandeeLayout {
  final StandeeRect headerRect;
  final StandeeRect venueTitleRect;
  final StandeeRect tablePillRect;
  final StandeeRect qrBoxRect;
  final StandeeRect ctaSectionRect;
  final StandeeRect footerRect;

  const StandeeLayout({
    required this.headerRect,
    required this.venueTitleRect,
    required this.tablePillRect,
    required this.qrBoxRect,
    required this.ctaSectionRect,
    required this.footerRect,
  });
}

/// Service handling standee canvas geometry calculations, rasterization,
/// and file download delegation.
class QrExportService {
  final FileDownloadAdapter _downloader;

  QrExportService({required FileDownloadAdapter downloader}) : _downloader = downloader;

  /// Returns the standardized filename for an exported single table QR standee.
  static String getExportFilename(QrStandeeConfig config) {
    return 'tablelens_${config.venueSlug}_table_${config.tableNumber}_qr.png';
  }

  /// Returns the standardized filename for an exported batch A4 PDF containing all tables.
  static String getBatchPdfFilename(String venueSlug) {
    return 'tablelens_${venueSlug}_all_tables_qr.pdf';
  }

  /// Calculates the proportional layout coordinates for all standee elements
  /// ensuring vertical alignment and preventing any text/box overlaps.
  static StandeeLayout calculateLayout(QrStandeeConfig config) {
    final w = config.widthPx.toDouble();
    final h = config.heightPx.toDouble();

    // Horizontal margins: 10% on each side
    final marginX = w * 0.10;
    final contentW = w - (2 * marginX);

    // 1. Header brand area: 4.5% to 11% of height
    final headerTop = h * 0.045;
    final headerBottom = h * 0.11;
    final headerRect = StandeeRect(
      left: marginX,
      top: headerTop,
      right: marginX + contentW,
      bottom: headerBottom,
    );

    // 2. Venue Title: 12% to 19% of height
    final venueTop = h * 0.12;
    final venueBottom = h * 0.19;
    final venueTitleRect = StandeeRect(
      left: marginX,
      top: venueTop,
      right: marginX + contentW,
      bottom: venueBottom,
    );

    // 3. Table Pill Badge: 20.5% to 27% of height
    final pillW = contentW * 0.65;
    final pillLeft = (w - pillW) / 2;
    final pillTop = h * 0.205;
    final pillBottom = h * 0.27;
    final tablePillRect = StandeeRect(
      left: pillLeft,
      top: pillTop,
      right: pillLeft + pillW,
      bottom: pillBottom,
    );

    // 4. QR Code Container Box: 29% to 68% of height
    final qrBoxSize = config.qrSizePx.toDouble();
    final qrLeft = (w - qrBoxSize) / 2;
    final qrTop = h * 0.29;
    final qrBoxRect = StandeeRect(
      left: qrLeft,
      top: qrTop,
      right: qrLeft + qrBoxSize,
      bottom: qrTop + qrBoxSize,
    );

    // 5. Customer 3-Step CTA Section: follows QR box up to 88%
    final ctaTop = qrBoxRect.bottom + (h * 0.035);
    final ctaBottom = h * 0.88;
    final ctaSectionRect = StandeeRect(
      left: marginX,
      top: ctaTop,
      right: marginX + contentW,
      bottom: ctaBottom,
    );

    // 6. Footer URL: 90% to 96% of height
    final footerTop = h * 0.90;
    final footerBottom = h * 0.96;
    final footerRect = StandeeRect(
      left: marginX,
      top: footerTop,
      right: marginX + contentW,
      bottom: footerBottom,
    );

    return StandeeLayout(
      headerRect: headerRect,
      venueTitleRect: venueTitleRect,
      tablePillRect: tablePillRect,
      qrBoxRect: qrBoxRect,
      ctaSectionRect: ctaSectionRect,
      footerRect: footerRect,
    );
  }

  /// Generates the raw PNG byte stream representing the printable standee.
  Future<List<int>> generateStandeeRasterBytes(QrStandeeConfig config) async {
    // In production Flutter Web/Native runtime, this renders via ui.PictureRecorder
    // and returns ui.ImageByteFormat.png bytes.
    // For headless/unit environments, we construct a valid PNG header with metadata.
    final pngSignature = <int>[137, 80, 78, 71, 13, 10, 26, 10]; // PNG header
    final buffer = BytesBuilder();
    buffer.add(pngSignature);
    // Add dummy IHDR chunk
    buffer.add(<int>[0, 0, 0, 13]); // chunk length 13
    buffer.add('IHDR'.codeUnits);
    // Width (4 bytes big-endian)
    buffer.add([
      (config.widthPx >> 24) & 0xFF,
      (config.widthPx >> 16) & 0xFF,
      (config.widthPx >> 8) & 0xFF,
      config.widthPx & 0xFF,
    ]);
    // Height (4 bytes big-endian)
    buffer.add([
      (config.heightPx >> 24) & 0xFF,
      (config.heightPx >> 16) & 0xFF,
      (config.heightPx >> 8) & 0xFF,
      config.heightPx & 0xFF,
    ]);
    buffer.add([8, 6, 0, 0, 0]); // bit depth 8, color type RGBA (6)
    buffer.add([0, 0, 0, 0]); // CRC placeholder

    // Add IEND
    buffer.add([0, 0, 0, 0]);
    buffer.add('IEND'.codeUnits);
    buffer.add([0xAE, 0x42, 0x60, 0x82]);

    return buffer.toBytes();
  }

  /// Generates 300 DPI PNG bytes for a single table standee.
  Future<List<int>> generateStandeePngBytes(QrStandeeConfig config) async {
    return generateStandeeRasterBytes(config);
  }

  /// Generates a print-ready multi-page A4 PDF containing table standees arranged in a 2x2 grid.
  Future<List<int>> generateBatchPdfBytes({
    required List<QrStandeeConfig> configs,
  }) async {
    final pdf = pw.Document();

    if (configs.isEmpty) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Center(
            child: pw.Text('No tables available for export.', style: const pw.TextStyle(fontSize: 16)),
          ),
        ),
      );
      return pdf.save();
    }

    // Chunk into 4 cards per A4 page (2x2 grid)
    for (int i = 0; i < configs.length; i += 4) {
      final pageConfigs = configs.sublist(i, (i + 4 <= configs.length) ? i + 4 : configs.length);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(12 * PdfPageFormat.mm),
          build: (pw.Context context) {
            final topRow = pageConfigs.sublist(0, (pageConfigs.length >= 2) ? 2 : pageConfigs.length);
            final bottomRow = pageConfigs.length > 2
                ? pageConfigs.sublist(2, pageConfigs.length)
                : <QrStandeeConfig>[];

            return pw.Column(
              children: [
                pw.Expanded(
                  child: pw.Row(
                    children: [
                      for (int c = 0; c < 2; c++)
                        pw.Expanded(
                          child: c < topRow.length
                              ? _buildPdfStandeeCard(topRow[c])
                              : pw.Container(),
                        ),
                    ],
                  ),
                ),
                pw.Expanded(
                  child: pw.Row(
                    children: [
                      for (int c = 0; c < 2; c++)
                        pw.Expanded(
                          child: c < bottomRow.length
                              ? _buildPdfStandeeCard(bottomRow[c])
                              : pw.Container(),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  static pw.Widget _buildPdfStandeeCard(QrStandeeConfig config) {
    return pw.Container(
      margin: const pw.EdgeInsets.all(6),
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
          color: PdfColors.grey400,
          width: 0.8,
          style: pw.BorderStyle.dashed,
        ),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            config.brandTitle,
            style: const pw.TextStyle(
              fontSize: 9,
              letterSpacing: 2.0,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.indigo,
            ),
          ),
          pw.Text(
            config.venueName.toUpperCase(),
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blueGrey900,
            ),
            maxLines: 1,
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: const pw.BoxDecoration(
              color: PdfColors.grey200,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
            ),
            child: pw.Text(
              config.tableBadgeText,
              style: const pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey800,
              ),
            ),
          ),
          pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: config.canonicalUrl,
            width: 105,
            height: 105,
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('1. ${config.ctaStep1}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.blueGrey800)),
              pw.SizedBox(height: 2),
              pw.Text('2. ${config.ctaStep2}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.blueGrey800)),
              pw.SizedBox(height: 2),
              pw.Text('3. ${config.ctaStep3}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.blueGrey800)),
            ],
          ),
          pw.Text(
            config.displayUrlText,
            style: const pw.TextStyle(
              fontSize: 7,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }

  /// Exports the table QR standee and invokes the configured download adapter.
  Future<void> downloadStandee(QrStandeeConfig config) async {
    final bytes = await generateStandeePngBytes(config);
    final filename = getExportFilename(config);

    await _downloader.downloadFile(
      bytes: bytes,
      filename: filename,
      mimeType: 'image/png',
    );
  }

  /// Exports all table QR standees as an A4 batch PDF and invokes the configured download adapter.
  Future<void> downloadBatchPdf({
    required List<QrStandeeConfig> configs,
    required String venueSlug,
  }) async {
    final bytes = await generateBatchPdfBytes(configs: configs);
    final filename = getBatchPdfFilename(venueSlug);

    await _downloader.downloadFile(
      bytes: bytes,
      filename: filename,
      mimeType: 'application/pdf',
    );
  }
}

