// Test suite for Seam 2: QrStandeeConfig
import 'package:ar_menu/features/tables/domain/qr_standee_config.dart';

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

  void expectThrows<T extends Object>(void Function() callback, String message) {
    bool didThrow = false;
    try {
      callback();
    } catch (e) {
      if (e is T) {
        didThrow = true;
      } else {
        throw Exception('$message (threw unexpected exception: $e)');
      }
    }
    if (!didThrow) {
      throw Exception('$message (expected ${T.toString()} but nothing was thrown)');
    }
  }

  print('\n=== Running Seam 2: QrStandeeConfig Tests ===');

  test('creates default 300 DPI configuration', () {
    final config = QrStandeeConfig(
      venueName: 'Trattoria Bella',
      venueSlug: 'trattoria-bella',
      tableNumber: 3,
    );

    expect(config.venueName == 'Trattoria Bella', 'venueName matches');
    expect(config.tableNumber == 3, 'tableNumber matches');
    expect(config.widthPx == 1200, 'default width is 1200 px');
    expect(config.heightPx == 1800, 'default height is 1800 px');
    expect(config.dpi == 300, 'default DPI is 300');
    expect(config.errorCorrection == QrErrorCorrectionLevel.medium, 'default error correction is Medium (M)');
    expect(
      config.canonicalUrl == 'https://tablelens.app/v/trattoria-bella/table/3',
      'canonical URL is properly generated',
    );
  });

  test('calculates physical print dimensions at 300 DPI', () {
    final config = QrStandeeConfig(
      venueName: 'Cafe Modern',
      venueSlug: 'cafe-modern',
      tableNumber: 1,
      widthPx: 1200,
      heightPx: 1800,
      dpi: 300,
    );

    // 1200 px / 300 dpi = 4 inches * 25.4 mm/inch = 101.6 mm
    // 1800 px / 300 dpi = 6 inches * 25.4 mm/inch = 152.4 mm
    expect((config.physicalWidthMm - 101.6).abs() < 0.1, 'physical width is ~101.6 mm');
    expect((config.physicalHeightMm - 152.4).abs() < 0.1, 'physical height is ~152.4 mm');
  });

  test('calculates printed QR matrix size in cm satisfying scan distance guidelines', () {
    final config = QrStandeeConfig(
      venueName: 'Cafe Modern',
      venueSlug: 'cafe-modern',
      tableNumber: 1,
      widthPx: 1200,
      heightPx: 1800,
      dpi: 300,
      qrSizePx: 650,
    );

    // 650 px / 300 dpi = 2.167 inches * 2.54 cm/inch = 5.50 cm
    final qrSizeCm = config.physicalQrSizeCm;
    expect(qrSizeCm >= 4.5, 'physical QR size ($qrSizeCm cm) meets >= 4.5 cm recommendation');
  });

  test('validates minimum canvas dimensions and positive DPI', () {
    expectThrows<ArgumentError>(() {
      QrStandeeConfig(
        venueName: 'Test',
        venueSlug: 'test',
        tableNumber: 1,
        widthPx: 100, // too small for printable standee
      );
    }, 'widthPx under minimum should throw ArgumentError');

    expectThrows<ArgumentError>(() {
      QrStandeeConfig(
        venueName: 'Test',
        venueSlug: 'test',
        tableNumber: 1,
        dpi: 50, // sub-screen DPI
      );
    }, 'dpi under 72 should throw ArgumentError');
  });

  test('validates non-empty venue name and valid slug', () {
    expectThrows<ArgumentError>(() {
      QrStandeeConfig(
        venueName: '   ',
        venueSlug: 'valid-slug',
        tableNumber: 1,
      );
    }, 'empty venue name should throw ArgumentError');

    expectThrows<ArgumentError>(() {
      QrStandeeConfig(
        venueName: 'Valid Name',
        venueSlug: 'INVALID_SLUG',
        tableNumber: 1,
      );
    }, 'invalid slug should throw ArgumentError');
  });

  print('\nSummary: $passed passed, $failed failed.');
  if (failed > 0) {
    throw Exception('Tests failed');
  }
}

