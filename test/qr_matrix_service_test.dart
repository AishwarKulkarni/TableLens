// Test suite for Seam 3: QrMatrixService
import 'package:ar_menu/features/tables/domain/qr_standee_config.dart';
import 'package:ar_menu/features/tables/services/qr_matrix_service.dart';

void main() {
  int passed = 0;
  int failed = 0;

  void test(String name, void Function() body) {
    try {
      body();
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

  print('\n=== Running Seam 3: QrMatrixService Tests ===');

  test('computes minimum QR version for 48-char canonical URL at Level M', () {
    // 'https://tablelens.app/v/trattoria-bella/table/4' is 48 chars
    final version = QrMatrixService.computeRecommendedVersion(
      payloadLength: 48,
      level: QrErrorCorrectionLevel.medium,
    );

    // Version 3 holds 42 bytes (too small), Version 4 holds 62 bytes (fits 48 chars)
    expect(version == 4, 'Expected Version 4 for 48 bytes at Level M, got $version');
  });

  test('computes QR module count based on version ((version - 1) * 4 + 21)', () {
    expect(QrMatrixService.getModuleCount(1) == 21, 'Version 1 is 21x21');
    expect(QrMatrixService.getModuleCount(3) == 29, 'Version 3 is 29x29');
    expect(QrMatrixService.getModuleCount(4) == 33, 'Version 4 is 33x33');
    expect(QrMatrixService.getModuleCount(10) == 57, 'Version 10 is 57x57');
  });

  test('calculates module pixel dimensions with 4-module quiet zone', () {
    // 680 px total QR area, Version 4 (33 modules) + 2 * 4 quiet zone = 41 total grid units
    const totalUnits = 33 + (2 * 4); // 41
    final moduleSize = QrMatrixService.calculateModuleSize(
      totalBoxPx: 680.0,
      version: 4,
      quietZoneModules: 4,
    );

    const expected = 680.0 / totalUnits;
    expect((moduleSize - expected).abs() < 0.001, 'module size is 680 / 41 (~16.58 px)');
    expect(moduleSize >= 10.0, 'module size at 300 DPI is generously large (> 10 px) for camera autofocus');
  });

  test('evaluates scan distance capability (10:1 viewing ratio)', () {
    // At 300 DPI, 680 px QR code has physical width: (680 / 300) * 2.54 = 5.75 cm
    const physicalWidthCm = (680.0 / 300.0) * 2.54;
    final maxRecommendedDistanceCm = QrMatrixService.calculateMaxScanningDistanceCm(physicalWidthCm);

    // 10:1 ratio gives ~57.5 cm max scanning distance (covers seated diner table reach of 35-50 cm)
    expect((maxRecommendedDistanceCm - 57.58).abs() < 1.0, 'max scan distance covers ~57.5 cm');
    expect(maxRecommendedDistanceCm >= 45.0, 'covers typical seated table distance of 45 cm');
  });

  print('\nSummary: $passed passed, $failed failed.');
  if (failed > 0) {
    throw Exception('Tests failed');
  }
}

