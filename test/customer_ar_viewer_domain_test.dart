import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/venue_theme.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';

void main() {
  group('Seam 1: VenueTheme & Gateway Hydration Tests', () {
    test('VenueTheme.fallback provides default Warm Coral and white text', () {
      final theme = VenueTheme.fallback();

      expect(theme.primaryColor, const Color(0xFFFF5722));
      expect(theme.onPrimary, const Color(0xFFFFFFFF));
      expect(theme.logoUrl, isNull);
    });

    test('VenueTheme.fromJson parses hex color and resolves logo URL', () {
      final json = {
        'primary_color': '#DC2626',
        'logo_path': 'v-demo-kitchen/logo.png',
      };
      final theme = VenueTheme.fromJson(
        json,
        logoCdnUrl: 'https://storage.tablelens.app/venue-assets/v-demo-kitchen/logo.png',
      );

      expect(theme.primaryColor, const Color(0xFFDC2626));
      expect(theme.onPrimary, const Color(0xFFFFFFFF));
      expect(
        theme.logoUrl,
        'https://storage.tablelens.app/venue-assets/v-demo-kitchen/logo.png',
      );
    });

    test('VenueTheme computes dark charcoal onPrimary when luminance > 0.4', () {
      // Saffron Gold (#F59E0B) has relative luminance > 0.4
      final saffronTheme = VenueTheme.fromJson({'primary_color': '#F59E0B'});
      expect(saffronTheme.onPrimary, const Color(0xFF111827));

      // Dark colors like Bistro Crimson (#DC2626) or Warm Coral (#FF5722) have luminance <= 0.4
      final coralTheme = VenueTheme.fromJson({'primary_color': '#FF5722'});
      expect(coralTheme.onPrimary, const Color(0xFFFFFFFF));
    });

    test('gateway hydrates venue by slug and table by number', () async {
      final gateway = FakeTableLensGateway();

      final venue = await gateway.authService.getVenueBySlug('demo-kitchen');
      expect(venue, isNotNull);
      expect(venue!.slug, 'demo-kitchen');
      expect(venue.name, 'Demo Kitchen');

      final notFoundVenue = await gateway.authService.getVenueBySlug('non-existent');
      expect(notFoundVenue, isNull);

      final table = await gateway.tableRepository.getTableByNumber(
        venueId: venue.id,
        tableNumber: 1,
      );
      expect(table, isNotNull);
      expect(table!.tableNumber, 1);

      final notFoundTable = await gateway.tableRepository.getTableByNumber(
        venueId: venue.id,
        tableNumber: 999,
      );
      expect(notFoundTable, isNull);
    });
  });
}

