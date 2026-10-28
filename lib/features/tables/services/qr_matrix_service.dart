import '../domain/qr_standee_config.dart';

/// Service computing QR matrix geometry, ISO/IEC 18004 version capacities,
/// quiet zone module boundaries, and physical scanning distance calculations.
class QrMatrixService {
  QrMatrixService._();

  /// ISO/IEC 18004 8-bit byte capacity table for Versions 1 through 10
  /// across error correction levels L, M, Q, H.
  static const Map<QrErrorCorrectionLevel, List<int>> byteCapacities = {
    QrErrorCorrectionLevel.low: [
      19, 34, 55, 80, 108, 136, 156, 194, 232, 274,
    ],
    QrErrorCorrectionLevel.medium: [
      16, 28, 44, 64, 86, 108, 124, 154, 182, 216,
    ],
    QrErrorCorrectionLevel.quartile: [
      13, 22, 34, 48, 62, 76, 88, 110, 132, 154,
    ],
    QrErrorCorrectionLevel.high: [
      9, 16, 26, 36, 46, 60, 66, 86, 100, 122,
    ],
  };

  /// Computes the smallest QR version (1 to 10) that can safely contain
  /// the payload bytes at the requested error correction level.
  static int computeRecommendedVersion({
    required int payloadLength,
    required QrErrorCorrectionLevel level,
  }) {
    final capacities = byteCapacities[level]!;
    for (int i = 0; i < capacities.length; i++) {
      if (payloadLength <= capacities[i]) {
        return i + 1; // QR versions are 1-indexed
      }
    }
    // Fallback to max supported version in table or Version 10
    return 10;
  }

  /// Returns the width/height in modules for a given QR version:
  /// Formula: `(version - 1) * 4 + 21` modules per side.
  static int getModuleCount(int version) {
    if (version < 1) throw ArgumentError.value(version, 'version', 'Must be >= 1');
    return (version - 1) * 4 + 21;
  }

  /// Calculates the exact pixel width/height per QR module on the canvas,
  /// factoring in the required quiet zone padding on all four sides.
  static double calculateModuleSize({
    required double totalBoxPx,
    required int version,
    int quietZoneModules = 4,
  }) {
    final modules = getModuleCount(version);
    final totalUnits = modules + (2 * quietZoneModules);
    return totalBoxPx / totalUnits;
  }

  /// Calculates the maximum reliable scanning distance in centimeters
  /// using the industry standard 10:1 distance-to-width rule.
  /// A 5 cm QR code is reliably scannable from up to 50 cm away.
  static double calculateMaxScanningDistanceCm(double physicalQrWidthCm) {
    return physicalQrWidthCm * 10.0;
  }
}

