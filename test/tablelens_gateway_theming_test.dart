import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';

void main() {
  group('Seam 2: Gateway Theming & Venue Settings Contract Tests', () {
    late FakeTableLensGateway gateway;

    setUp(() {
      gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-demo-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );
    });

    test('updateVenueSettings updates venue name, primaryColor, and logoPath', () async {
      final initialVenue = await gateway.authService.getCurrentVenue();
      expect(initialVenue, isNotNull);
      expect(initialVenue!.name, equals('Demo Kitchen'));
      expect(initialVenue.primaryColor, equals('#FF5722'));
      expect(initialVenue.logoPath, isNull);

      final updated = await gateway.authService.updateVenueSettings(
        venueId: 'v-demo-kitchen',
        name: 'Artisan Bistro',
        primaryColor: '#059669',
        logoPath: 'v-demo-kitchen/logo.png',
      );

      expect(updated.name, equals('Artisan Bistro'));
      expect(updated.primaryColor, equals('#059669'));
      expect(updated.logoPath, equals('v-demo-kitchen/logo.png'));
      expect(updated.slug, equals('demo-kitchen'), reason: 'Slug must remain immutable');

      // Verify persistent in gateway
      final reloaded = await gateway.authService.getCurrentVenue();
      expect(reloaded!.name, equals('Artisan Bistro'));
      expect(reloaded.primaryColor, equals('#059669'));
      expect(reloaded.logoPath, equals('v-demo-kitchen/logo.png'));
    });

    test('updateVenueSettings rejects empty venue name and invalid hex color', () async {
      expect(
        () => gateway.authService.updateVenueSettings(
          venueId: 'v-demo-kitchen',
          name: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => gateway.authService.updateVenueSettings(
          venueId: 'v-demo-kitchen',
          name: 'Demo Kitchen',
          primaryColor: 'invalid-hex',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('updateVenueSettings throws if venue does not exist', () async {
      expect(
        () => gateway.authService.updateVenueSettings(
          venueId: 'non-existent-id',
          name: 'Demo',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('uploadVenueAsset stores in venue-assets bucket and generates public URL', () async {
      final bytes = [137, 80, 78, 71, 13, 10, 26, 10]; // PNG header bytes
      final path = await gateway.storageService.uploadVenueAsset(
        venueId: 'v-demo-kitchen',
        fileName: 'logo.png',
        bytes: bytes,
      );

      expect(path, equals('v-demo-kitchen/logo.png'));

      final publicUrl = gateway.storageService.getAssetPublicUrl(
        bucket: 'venue-assets',
        path: path,
      );
      expect(publicUrl, contains('venue-assets/v-demo-kitchen/logo.png'));

      // Delete asset
      await gateway.storageService.deleteAsset(bucket: 'venue-assets', path: path);
    });
  });
}
