import '../../../core/constants/url_constants.dart';
import '../../../core/utils/table_url_service.dart';

/// QR error correction levels conforming to ISO/IEC 18004.
enum QrErrorCorrectionLevel {
  /// Level L: ~7% error recovery.
  low,

  /// Level M: ~15% error recovery. Recommended default for clean table standees.
  medium,

  /// Level Q: ~25% error recovery. Recommended if an embedded center logo is present.
  quartile,

  /// Level H: ~30% error recovery.
  high,
}

/// Domain configuration model representing a printable TableLens QR standee.
class QrStandeeConfig {
  /// Display name of the restaurant or venue (e.g. "Trattoria Bella").
  final String venueName;

  /// URL-safe venue slug (e.g. "trattoria-bella").
  final String venueSlug;

  /// Physical dining table number (positive integer >= 1).
  final int tableNumber;

  /// Target base domain (defaults to [UrlConstants.defaultBaseUrl]).
  final String baseUrl;

  /// Pixel width of the standee image (defaults to 1200 px).
  final int widthPx;

  /// Pixel height of the standee image (defaults to 1800 px).
  final int heightPx;

  /// Target dots-per-inch for print resolution (defaults to 300 DPI).
  final int dpi;

  /// Pixel size allocated for the square QR code matrix on the canvas (defaults to 680 px).
  final int qrSizePx;

  /// Error correction level for the QR matrix.
  final QrErrorCorrectionLevel errorCorrection;

  /// Header brand label (defaults to "TABLELENS").
  final String brandTitle;

  /// Step 1 customer instruction call-to-action.
  final String ctaStep1;

  /// Step 2 customer instruction call-to-action.
  final String ctaStep2;

  /// Step 3 customer instruction call-to-action.
  final String ctaStep3;

  /// Precomputed canonical URL encoded into the QR code.
  final String canonicalUrl;

  QrStandeeConfig({
    required this.venueName,
    required this.venueSlug,
    required this.tableNumber,
    this.baseUrl = UrlConstants.defaultBaseUrl,
    this.widthPx = 1200,
    this.heightPx = 1800,
    this.dpi = 300,
    this.qrSizePx = 680,
    this.errorCorrection = QrErrorCorrectionLevel.medium,
    this.brandTitle = 'TABLELENS',
    this.ctaStep1 = 'Scan with your phone camera',
    this.ctaStep2 = 'Explore dishes in 3D AR on your table',
    this.ctaStep3 = 'Send order directly to kitchen',
  }) : canonicalUrl = TableUrlService.buildCanonicalUrl(
          venueSlug: venueSlug,
          tableNumber: tableNumber,
          baseUrl: baseUrl,
        ) {
    if (venueName.trim().isEmpty) {
      throw ArgumentError.value(
          venueName, 'venueName', 'Venue name cannot be empty.');
    }
    if (widthPx < 400) {
      throw ArgumentError.value(
          widthPx, 'widthPx', 'Width must be at least 400 px.');
    }
    if (heightPx < 600) {
      throw ArgumentError.value(
          heightPx, 'heightPx', 'Height must be at least 600 px.');
    }
    if (dpi < 72) {
      throw ArgumentError.value(dpi, 'dpi', 'DPI must be at least 72.');
    }
    if (qrSizePx <= 0 || qrSizePx >= widthPx) {
      throw ArgumentError.value(qrSizePx, 'qrSizePx',
          'QR size must be positive and fit within canvas width.');
    }
  }

  /// Physical card width in millimeters at the configured DPI.
  double get physicalWidthMm => (widthPx / dpi) * 25.4;

  /// Physical card height in millimeters at the configured DPI.
  double get physicalHeightMm => (heightPx / dpi) * 25.4;

  /// Physical printed QR matrix size in centimeters.
  double get physicalQrSizeCm => (qrSizePx / dpi) * 2.54;

  /// Canvas aspect ratio (width / height).
  double get aspectRatio => widthPx / heightPx;

  /// Display text for table header badge (e.g. "TABLE 4").
  String get tableBadgeText => 'TABLE $tableNumber';

  /// Printable footer text showing URL.
  String get displayUrlText =>
      canonicalUrl.replaceFirst(RegExp(r'^https?://'), '');
}
