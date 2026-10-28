// Test suite for Seam 1: TableUrlService
import 'package:ar_menu/core/utils/table_url_service.dart';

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

  print('\n=== Running Seam 1: TableUrlService Tests ===');

  test('validates valid venue slugs conforming to DB constraint', () {
    expect(TableUrlService.isValidVenueSlug('pizza-palace'), 'pizza-palace should be valid');
    expect(TableUrlService.isValidVenueSlug('demo-kitchen'), 'demo-kitchen should be valid');
    expect(TableUrlService.isValidVenueSlug('tacos123'), 'tacos123 should be valid');
    expect(TableUrlService.isValidVenueSlug('a'), 'single char slug should be valid');
    expect(TableUrlService.isValidVenueSlug('cafe-bistro-delight'), 'multi-hyphen slug should be valid');
  });

  test('rejects invalid venue slugs (uppercase, spaces, double hyphens, edge hyphens)', () {
    expect(!TableUrlService.isValidVenueSlug(''), 'empty slug is invalid');
    expect(!TableUrlService.isValidVenueSlug('Pizza-Palace'), 'uppercase is invalid');
    expect(!TableUrlService.isValidVenueSlug('pizza_palace'), 'underscores are invalid');
    expect(!TableUrlService.isValidVenueSlug('pizza palace'), 'spaces are invalid');
    expect(!TableUrlService.isValidVenueSlug('-pizza'), 'leading hyphen is invalid');
    expect(!TableUrlService.isValidVenueSlug('pizza-'), 'trailing hyphen is invalid');
    expect(!TableUrlService.isValidVenueSlug('pizza--palace'), 'consecutive hyphens are invalid');
    expect(!TableUrlService.isValidVenueSlug('pizza@palace'), 'symbols are invalid');
  });

  test('sanitizes venue name text into valid lowercase hyphenated slug', () {
    expect(TableUrlService.sanitizeSlug('Trattoria Bella!') == 'trattoria-bella', 'symbols and spaces sanitized');
    expect(TableUrlService.sanitizeSlug('  Cafe & Bistro 101  ') == 'cafe-bistro-101', 'leading/trailing spaces and symbols sanitized');
    expect(TableUrlService.sanitizeSlug('Pizza-Palace') == 'pizza-palace', 'uppercase lowercased');
    expect(TableUrlService.sanitizeSlug('--Double--Hyphen--') == 'double-hyphen', 'consecutive and edge hyphens stripped');
  });

  test('validates table numbers (must be >= 1)', () {
    expect(TableUrlService.isValidTableNumber(1), 'table 1 is valid');
    expect(TableUrlService.isValidTableNumber(42), 'table 42 is valid');
    expect(!TableUrlService.isValidTableNumber(0), 'table 0 is invalid');
    expect(!TableUrlService.isValidTableNumber(-1), 'table -1 is invalid');
  });

  test('builds canonical URL with default base URL', () {
    final url = TableUrlService.buildCanonicalUrl(
      venueSlug: 'trattoria-bella',
      tableNumber: 4,
    );
    expect(
      url == 'https://tablelens.app/v/trattoria-bella/table/4',
      'Expected https://tablelens.app/v/trattoria-bella/table/4, got $url',
    );
  });

  test('builds canonical URL with custom base URL', () {
    final url = TableUrlService.buildCanonicalUrl(
      venueSlug: 'trattoria-bella',
      tableNumber: 12,
      baseUrl: 'staging.tablelens.app',
    );
    expect(
      url == 'https://staging.tablelens.app/v/trattoria-bella/table/12',
      'Expected https://staging.tablelens.app/v/trattoria-bella/table/12, got $url',
    );
  });

  test('buildCanonicalUrl strips trailing slash from custom base URL', () {
    final url = TableUrlService.buildCanonicalUrl(
      venueSlug: 'demo-kitchen',
      tableNumber: 1,
      baseUrl: 'http://localhost:3000/',
    );
    expect(
      url == 'http://localhost:3000/v/demo-kitchen/table/1',
      'Expected http://localhost:3000/v/demo-kitchen/table/1, got $url',
    );
  });

  test('buildCanonicalUrl throws on invalid venue slug or table number', () {
    expectThrows<ArgumentError>(() {
      TableUrlService.buildCanonicalUrl(venueSlug: 'Invalid Slug!', tableNumber: 1);
    }, 'should throw ArgumentError for invalid slug');

    expectThrows<ArgumentError>(() {
      TableUrlService.buildCanonicalUrl(venueSlug: 'pizza-palace', tableNumber: 0);
    }, 'should throw ArgumentError for table 0');
  });

  test('normalizes subdomain URLs into canonical path', () {
    final canonical1 = TableUrlService.normalizeToCanonicalPath(
      'https://pizza-palace.tablelens.app/table/3',
      rootDomain: 'tablelens.app',
    );
    expect(
      canonical1 == '/v/pizza-palace/table/3',
      'Expected /v/pizza-palace/table/3, got $canonical1',
    );

    final canonical2 = TableUrlService.normalizeToCanonicalPath(
      '/v/demo-kitchen/table/7',
      rootDomain: 'tablelens.app',
    );
    expect(
      canonical2 == '/v/demo-kitchen/table/7',
      'Expected unchanged /v/demo-kitchen/table/7, got $canonical2',
    );
  });

  print('\nSummary: $passed passed, $failed failed.');
  if (failed > 0) {
    throw Exception('Tests failed');
  }
}

