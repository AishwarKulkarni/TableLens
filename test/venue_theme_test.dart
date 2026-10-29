import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/venue_theme.dart';
import 'package:ar_menu/core/utils/venue_asset_validator.dart';

void main() {
  group('Seam 1: VenueTheme & VenueAssetValidator Domain Tests', () {
    test('provides 8 curated dining color presets with Warm Coral as default', () {
      expect(VenueTheme.curatedPresets.length, equals(8));

      final presetMap = {
        for (final p in VenueTheme.curatedPresets) p.name: p.hexCode.toUpperCase()
      };

      expect(presetMap['Warm Coral'], equals('#FF5722'));
      expect(presetMap['Bistro Crimson'], equals('#DC2626'));
      expect(presetMap['Saffron Gold'], equals('#F59E0B'));
      expect(presetMap['Botanical Emerald'], equals('#059669'));
      expect(presetMap['Rustic Terracotta'], equals('#C2410C'));
      expect(presetMap['Ocean Teal'], equals('#0D9488'));
      expect(presetMap['Espresso Bronze'], equals('#78350F'));
      expect(presetMap['Midnight Luxe'], equals('#4F46E5'));

      final fallback = VenueTheme.fallback();
      expect(fallback.primaryColorHex.toUpperCase(), equals('#FF5722'));
      expect(fallback.primaryColor, equals(const Color(0xFFFF5722)));
    });

    test('validates 6-digit hex color strings conforming to DB check constraint', () {
      expect(VenueTheme.isValidHex('#FF5722'), isTrue);
      expect(VenueTheme.isValidHex('#dc2626'), isTrue);
      expect(VenueTheme.isValidHex('#F59E0B'), isTrue);
      expect(VenueTheme.isValidHex('#000000'), isTrue);
      expect(VenueTheme.isValidHex('#ffffff'), isTrue);

      // Invalid cases
      expect(VenueTheme.isValidHex('FF5722'), isFalse, reason: 'Missing leading #');
      expect(VenueTheme.isValidHex('#FF572'), isFalse, reason: '5 digits');
      expect(VenueTheme.isValidHex('#FF5722A'), isFalse, reason: '7 digits');
      expect(VenueTheme.isValidHex('#GG1122'), isFalse, reason: 'Non-hex character');
      expect(VenueTheme.isValidHex(''), isFalse, reason: 'Empty string');
      expect(VenueTheme.isValidHex('#12 45'), isFalse, reason: 'Contains whitespace');
    });

    test('calculates W3C relative luminance and onPrimary contrast threshold (> 0.4)', () {
      const darkCharcoal = Color(0xFF111827);
      const pureWhite = Color(0xFFFFFFFF);

      // Saffron Gold (#F59E0B): luminance > 0.4 -> dark charcoal
      final saffronGold = VenueTheme.fromHex('#F59E0B');
      expect(saffronGold.luminance, greaterThan(0.4));
      expect(saffronGold.onPrimary, equals(darkCharcoal));

      // Pure White (#FFFFFF): luminance 1.0 > 0.4 -> dark charcoal
      final white = VenueTheme.fromHex('#FFFFFF');
      expect(white.luminance, closeTo(1.0, 0.001));
      expect(white.onPrimary, equals(darkCharcoal));

      // Warm Coral (#FF5722): luminance < 0.4 -> pure white
      final warmCoral = VenueTheme.fromHex('#FF5722');
      expect(warmCoral.luminance, lessThan(0.4));
      expect(warmCoral.onPrimary, equals(pureWhite));

      // Bistro Crimson (#DC2626): luminance < 0.4 -> pure white
      final bistroCrimson = VenueTheme.fromHex('#DC2626');
      expect(bistroCrimson.luminance, lessThan(0.4));
      expect(bistroCrimson.onPrimary, equals(pureWhite));

      // Botanical Emerald (#059669): luminance < 0.4 -> pure white
      final botanicalEmerald = VenueTheme.fromHex('#059669');
      expect(botanicalEmerald.luminance, lessThan(0.4));
      expect(botanicalEmerald.onPrimary, equals(pureWhite));

      // Midnight Luxe (#4F46E5): luminance < 0.4 -> pure white
      final midnightLuxe = VenueTheme.fromHex('#4F46E5');
      expect(midnightLuxe.luminance, lessThan(0.4));
      expect(midnightLuxe.onPrimary, equals(pureWhite));

      // Pure Black (#000000): luminance 0.0 < 0.4 -> pure white
      final black = VenueTheme.fromHex('#000000');
      expect(black.luminance, closeTo(0.0, 0.001));
      expect(black.onPrimary, equals(pureWhite));
    });

    test('serializes to and from JSON adhering to venues.theme JSONB schema', () {
      final theme = VenueTheme(
        primaryColorHex: '#0D9488',
        logoPath: 'v-demo-kitchen/logo.png',
        logoUrl: 'https://storage.tablelens.app/venue-assets/v-demo-kitchen/logo.png?v=123',
      );

      final json = theme.toJson();
      expect(json, equals({
        'primary_color': '#0D9488',
        'logo_path': 'v-demo-kitchen/logo.png',
      }));

      final parsed = VenueTheme.fromJson(json, logoCdnUrl: 'https://storage.tablelens.app/venue-assets/v-demo-kitchen/logo.png?v=123');
      expect(parsed.primaryColorHex, equals('#0D9488'));
      expect(parsed.primaryColor, equals(const Color(0xFF0D9488)));
      expect(parsed.logoPath, equals('v-demo-kitchen/logo.png'));
      expect(parsed.logoUrl, equals('https://storage.tablelens.app/venue-assets/v-demo-kitchen/logo.png?v=123'));
    });

    test('handles null and missing properties with graceful fallbacks', () {
      final fallback = VenueTheme.fromJson(null);
      expect(fallback.primaryColorHex, equals('#FF5722'));
      expect(fallback.logoPath, isNull);
      expect(fallback.logoUrl, isNull);

      final partial = VenueTheme.fromJson({'primary_color': null, 'logo_path': null});
      expect(partial.primaryColorHex, equals('#FF5722'));
      expect(partial.logoPath, isNull);
    });

    test('validates logo image upload format and file size limit (<= 2 MB)', () {
      const maxBytes = 2 * 1024 * 1024; // 2097152 bytes

      // Valid extensions
      expect(VenueAssetValidator.validateLogoFile(extension: 'png', byteLength: maxBytes).isValid, isTrue);
      expect(VenueAssetValidator.validateLogoFile(extension: 'PNG', byteLength: 1024).isValid, isTrue);
      expect(VenueAssetValidator.validateLogoFile(extension: 'jpg', byteLength: 50000).isValid, isTrue);
      expect(VenueAssetValidator.validateLogoFile(extension: 'jpeg', byteLength: 50000).isValid, isTrue);
      expect(VenueAssetValidator.validateLogoFile(extension: 'webp', byteLength: 50000).isValid, isTrue);

      // Invalid extensions
      final invalidExt = VenueAssetValidator.validateLogoFile(extension: 'svg', byteLength: 1000);
      expect(invalidExt.isValid, isFalse);
      expect(invalidExt.errorMessage, contains('PNG, JPEG, or WEBP'));

      final invalidExt2 = VenueAssetValidator.validateLogoFile(extension: 'gif', byteLength: 1000);
      expect(invalidExt2.isValid, isFalse);

      // File size exceeded
      final oversize = VenueAssetValidator.validateLogoFile(extension: 'png', byteLength: maxBytes + 1);
      expect(oversize.isValid, isFalse);
      expect(oversize.errorMessage, contains('2 MB'));
    });
  });
}
