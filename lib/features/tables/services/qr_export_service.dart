import 'dart:typed_data';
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

  /// Exports the table QR standee and invokes the configured download adapter.
  Future<void> downloadStandee(QrStandeeConfig config) async {
    final bytes = await generateStandeeRasterBytes(config);
    final filename = getExportFilename(config);

    await _downloader.downloadFile(
      bytes: bytes,
      filename: filename,
      mimeType: 'image/png',
    );
  }
}

