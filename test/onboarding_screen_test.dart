import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/screens/onboarding_screen.dart';

void main() {
  group('Seam 1: OnboardingScreen Form, Sanitization & Provisioning Tests', () {
    late FakeTableLensGateway gateway;

    setUp(() {
      // User is logged in without venue
      gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-new-owner',
          email: 'newowner@cafe.com',
          venueId: null,
        ),
      );
    });

    Widget createSubject() {
      return MaterialApp(
        home: OnboardingScreen(
          authService: gateway.authService,
        ),
      );
    }

    testWidgets('renders all expected form fields and prompt elements', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      expect(find.text('Set up your Venue'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2)); // Name & Slug
      expect(find.widgetWithText(ElevatedButton, 'Launch Venue'), findsOneWidget);
      expect(find.textContaining('tablelens.app/v/'), findsOneWidget);
    });

    testWidgets('auto-generates and live-sanitizes slug when venue name is entered', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      final nameField = find.byKey(const ValueKey('onboarding_venue_name_input'));
      final slugField = find.byKey(const ValueKey('onboarding_venue_slug_input'));

      await tester.enterText(nameField, 'Bella Napoli Pizzeria!');
      await tester.pumpAndSettle();

      // Slug should be auto-derived in lowercase-hyphenated format
      final slugEditable = tester.widget<TextFormField>(slugField);
      expect(slugEditable.controller?.text, 'bella-napoli-pizzeria');
    });

    testWidgets('validates required fields and slug format', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(ElevatedButton, 'Launch Venue');
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your venue name'), findsOneWidget);
      expect(find.text('Please enter a venue slug'), findsOneWidget);

      // Now enter invalid slug manually
      final nameField = find.byKey(const ValueKey('onboarding_venue_name_input'));
      final slugField = find.byKey(const ValueKey('onboarding_venue_slug_input'));
      await tester.enterText(nameField, 'Test Venue');
      await tester.enterText(slugField, 'invalid--slug');
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Slug may only contain lowercase letters, numbers, and single hyphens'), findsOneWidget);
      expect(gateway.authService.currentVenueId, isNull);
    });

    testWidgets('submitting valid venue provisions venue and updates profile', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      final nameField = find.byKey(const ValueKey('onboarding_venue_name_input'));
      final slugField = find.byKey(const ValueKey('onboarding_venue_slug_input'));
      final submitBtn = find.widgetWithText(ElevatedButton, 'Launch Venue');

      await tester.enterText(nameField, 'Trattoria Bella');
      await tester.enterText(slugField, 'trattoria-bella');
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(gateway.authService.currentVenueId, 'v-trattoria-bella');
      final venue = await gateway.authService.getCurrentVenue();
      expect(venue?.name, 'Trattoria Bella');
      expect(venue?.slug, 'trattoria-bella');
    });

    testWidgets('displays error when slug is already claimed', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      final nameField = find.byKey(const ValueKey('onboarding_venue_name_input'));
      final slugField = find.byKey(const ValueKey('onboarding_venue_slug_input'));
      final submitBtn = find.widgetWithText(ElevatedButton, 'Launch Venue');

      // 'demo-kitchen' is already seeded in FakeTableLensGateway
      await tester.enterText(nameField, 'Demo Kitchen Copy');
      await tester.enterText(slugField, 'demo-kitchen');
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('already claimed'), findsOneWidget);
      expect(gateway.authService.currentVenueId, isNull);
    });
  });
}

