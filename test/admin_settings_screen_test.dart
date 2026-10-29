import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/domain/models/venue.dart';
import 'package:ar_menu/core/domain/models/venue_theme.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import 'package:ar_menu/core/presentation/screens/admin/admin_settings_screen.dart';
import 'package:ar_menu/core/services/asset_file_picker.dart';

void main() {
  group('Seam 3: AdminSettingsScreen UI & Integration Tests', () {
    late FakeTableLensGateway gateway;
    late FakeAssetFilePicker filePicker;

    setUp(() {
      gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-demo-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );
      filePicker = FakeAssetFilePicker();
    });

    void setupDesktopViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Widget buildTestWidget({Venue? venue}) {
      return MaterialApp(
        home: TableLensGatewayScope(
          gateway: gateway,
          child: Scaffold(
            body: AdminSettingsScreen(
              filePicker: filePicker,
            ),
          ),
        ),
      );
    }

    testWidgets('renders venue profile fields with editable name, immutable slug, and owner email', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Venue Settings & White-Label Theming'), findsOneWidget);

      // Venue name field is editable and initialized with 'Demo Kitchen'
      final nameField = find.byKey(const ValueKey('venue-name-input'));
      expect(nameField, findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Demo Kitchen'), findsOneWidget);

      // Venue slug field is immutable
      final slugField = find.byKey(const ValueKey('venue-slug-input'));
      expect(slugField, findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'demo-kitchen'), findsOneWidget);
      final textField = tester.widget<TextField>(
        find.descendant(of: slugField, matching: find.byType(TextField)),
      );
      expect(textField.readOnly, isTrue);

      // Copy Live URL button is present
      expect(find.byKey(const ValueKey('copy-live-url-button')), findsOneWidget);

      // Owner email is displayed
      final emailField = find.byKey(const ValueKey('owner-email-input'));
      expect(emailField, findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'owner@demokitchen.com'), findsOneWidget);
    });

    testWidgets('tapping Copy Live URL button copies canonical URL to clipboard and shows snackbar', (tester) async {
      setupDesktopViewport(tester);
      final log = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (MethodCall methodCall) async {
        log.add(methodCall);
        return null;
      });

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('copy-live-url-button')));
      await tester.pumpAndSettle();

      // Verify clipboard call
      expect(log.any((call) => call.method == 'Clipboard.setData'), isTrue);
      final setCall = log.firstWhere((call) => call.method == 'Clipboard.setData');
      expect((setCall.arguments as Map)['text'], contains('/v/demo-kitchen/table/1'));

      // Verify snackbar
      expect(find.textContaining('Copied live table URL'), findsOneWidget);
    });

    testWidgets('renders all 8 curated color presets and tapping updates hex input, contrast, and mockup', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Verify all 8 preset chips are rendered
      for (final preset in VenueTheme.curatedPresets) {
        expect(find.byKey(ValueKey('preset-${preset.hexCode}')), findsOneWidget);
      }

      // Tap Saffron Gold (#F59E0B)
      final saffronFinder = find.byKey(const ValueKey('preset-#F59E0B'));
      await tester.ensureVisible(saffronFinder);
      await tester.tap(saffronFinder);
      await tester.pumpAndSettle();

      // Custom hex field updates to #F59E0B
      final hexField = tester.widget<TextFormField>(find.byKey(const ValueKey('custom-hex-input')));
      expect(hexField.controller?.text.toUpperCase(), equals('#F59E0B'));

      // Contrast badge indicates dark charcoal text on #F59E0B
      expect(find.byKey(const ValueKey('contrast-badge')), findsOneWidget);
      expect(find.textContaining('Charcoal Text'), findsOneWidget);

      // Tap Botanical Emerald (#059669)
      final emeraldFinder = find.byKey(const ValueKey('preset-#059669'));
      await tester.ensureVisible(emeraldFinder);
      await tester.tap(emeraldFinder);
      await tester.pumpAndSettle();

      expect(find.textContaining('White Text'), findsOneWidget);
    });

    testWidgets('entering custom hex code validates regex and updates preview live', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final hexField = find.byKey(const ValueKey('custom-hex-input'));
      await tester.ensureVisible(hexField);

      // Enter invalid hex
      await tester.enterText(hexField, 'not-a-hex');
      await tester.pumpAndSettle();

      // Tap Save to trigger validation
      final saveBtn = find.byKey(const ValueKey('save-settings-button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('valid 6-digit hex'), findsOneWidget);

      // Enter valid custom hex
      await tester.enterText(hexField, '#4F46E5');
      await tester.pumpAndSettle();

      // Check contrast badge reflects Midnight Luxe
      expect(find.textContaining('White Text on #4F46E5'), findsOneWidget);
    });

    testWidgets('interactive mobile mockup card renders live accent color and venue name', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final mockupCard = find.byKey(const ValueKey('mobile-mockup-card'));
      expect(mockupCard, findsOneWidget);

      // Initially renders DEMO KITCHEN fallback in mockup header
      expect(find.descendant(of: mockupCard, matching: find.text('DEMO KITCHEN')), findsOneWidget);

      // Active category in mockup
      expect(find.descendant(of: mockupCard, matching: find.text('Starters')), findsOneWidget);

      // Add to Cart button in mockup
      expect(find.descendant(of: mockupCard, matching: find.textContaining('Add to Cart')), findsOneWidget);
    });

    testWidgets('uploading valid logo updates preview and persists on save', (tester) async {
      setupDesktopViewport(tester);
      const validPng = <int>[
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ];

      filePicker.nextResult = PickedAsset(
        name: 'bistro-logo.png',
        bytes: validPng,
        size: validPng.length,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap Upload Logo
      final uploadBtn = find.byKey(const ValueKey('upload-logo-button'));
      await tester.ensureVisible(uploadBtn);
      await tester.tap(uploadBtn);
      await tester.pumpAndSettle();

      // Should show newly selected file info
      expect(find.textContaining('bistro-logo.png'), findsOneWidget);

      // Save settings
      final saveBtn = find.byKey(const ValueKey('save-settings-button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('saved successfully'), findsOneWidget);

      // Verify persistent in gateway ({venue_id}/logo.{ext})
      final currentVenue = await gateway.authService.getCurrentVenue();
      expect(currentVenue!.logoPath, equals('v-demo-kitchen/logo.png'));
    });

    testWidgets('uploading invalid logo (oversized) displays error message', (tester) async {
      setupDesktopViewport(tester);
      filePicker.nextResult = const PickedAsset(
        name: 'huge-logo.png',
        bytes: [1, 2, 3],
        size: 3 * 1024 * 1024, // 3 MB > 2 MB limit
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final uploadBtn = find.byKey(const ValueKey('upload-logo-button'));
      await tester.ensureVisible(uploadBtn);
      await tester.tap(uploadBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('exceeds the 2 MB limit'), findsOneWidget);
    });

    testWidgets('remove logo dialog confirms removal and resets logo', (tester) async {
      setupDesktopViewport(tester);
      // First update venue to have a logo
      await gateway.authService.updateVenueSettings(
        venueId: 'v-demo-kitchen',
        name: 'Demo Kitchen',
        logoPath: 'v-demo-kitchen/existing-logo.png',
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap Remove Logo
      final removeBtn = find.byKey(const ValueKey('remove-logo-button'));
      await tester.ensureVisible(removeBtn);
      await tester.tap(removeBtn);
      await tester.pumpAndSettle();

      // Confirm dialog appears
      expect(find.byKey(const ValueKey('remove-logo-dialog')), findsOneWidget);
      expect(find.text('Remove Venue Logo?'), findsOneWidget);

      // Tap Confirm in dialog
      await tester.tap(find.byKey(const ValueKey('confirm-remove-logo-button')));
      await tester.pumpAndSettle();

      // Save changes
      final saveBtn = find.byKey(const ValueKey('save-settings-button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      final currentVenue = await gateway.authService.getCurrentVenue();
      expect(currentVenue!.logoPath, isNull);
    });

    testWidgets('reset to default restores Warm Coral and removes logo', (tester) async {
      setupDesktopViewport(tester);
      // Set non-default color and logo
      await gateway.authService.updateVenueSettings(
        venueId: 'v-demo-kitchen',
        name: 'Demo Kitchen',
        primaryColor: '#059669',
        logoPath: 'v-demo-kitchen/existing-logo.png',
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap Reset to Default
      final resetBtn = find.byKey(const ValueKey('reset-theme-button'));
      await tester.ensureVisible(resetBtn);
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();

      // Custom hex field is reset to #FF5722
      final hexField = tester.widget<TextFormField>(find.byKey(const ValueKey('custom-hex-input')));
      expect(hexField.controller?.text.toUpperCase(), equals('#FF5722'));

      // Save changes
      final saveBtn = find.byKey(const ValueKey('save-settings-button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      final currentVenue = await gateway.authService.getCurrentVenue();
      expect(currentVenue!.primaryColor, equals('#FF5722'));
      expect(currentVenue.logoPath, isNull);
    });
  });
}
