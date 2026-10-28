import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/tablelens_app.dart';
import 'package:flutter/material.dart';

void main() {
  group('Seam 3: End-to-End Auth & Venue Onboarding Integration Flow', () {
    testWidgets('valid login routes to /admin if venue exists', (tester) async {
      final gateway = FakeTableLensGateway(); // Starts unauthenticated
      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/login',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign in to Venue'), findsOneWidget);

      // Enter demo owner credentials
      await tester.enterText(find.byKey(const ValueKey('login_email_input')), 'owner@demokitchen.com');
      await tester.enterText(find.byKey(const ValueKey('login_password_input')), 'password123');
      await tester.tap(find.byKey(const ValueKey('login_submit_btn')));
      await tester.pumpAndSettle();

      // Should be redirected to /admin shell with Demo Kitchen venue name
      expect(find.textContaining('Demo Kitchen'), findsOneWidget);
      expect(find.text('Dashboard'), findsWidgets);
      expect(gateway.authService.currentUser?.email, 'owner@demokitchen.com');
      expect(gateway.authService.currentVenueId, 'v-demo-kitchen');
    });

    testWidgets('login without venue redirects to /onboarding', (tester) async {
      final gateway = FakeTableLensGateway();
      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/login',
        ),
      );
      await tester.pumpAndSettle();

      // Enter new owner credentials (venueId will be null)
      await tester.enterText(find.byKey(const ValueKey('login_email_input')), 'newowner@cafe.com');
      await tester.enterText(find.byKey(const ValueKey('login_password_input')), 'password123');
      await tester.tap(find.byKey(const ValueKey('login_submit_btn')));
      await tester.pumpAndSettle();

      // Should be redirected to /onboarding
      expect(find.text('Set up your Venue'), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding_venue_name_input')), findsOneWidget);
      expect(gateway.authService.currentUser?.email, 'newowner@cafe.com');
      expect(gateway.authService.currentVenueId, isNull);
    });

    testWidgets('onboarding submission creates venue, updates profile, and redirects to /admin', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-new',
          email: 'newowner@cafe.com',
          venueId: null, // Needs onboarding
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/onboarding',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Set up your Venue'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('onboarding_venue_name_input')), 'Bistro Paradiso');
      await tester.pumpAndSettle();

      // Slug should be auto-populated
      expect(find.text('bistro-paradiso'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('onboarding_submit_btn')));
      await tester.pumpAndSettle();

      // Should redirect to /admin and display new venue name
      expect(find.textContaining('Bistro Paradiso'), findsOneWidget);
      expect(gateway.authService.currentVenueId, 'v-bistro-paradiso');
    });

    testWidgets('logout terminates session and redirects back to /login', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-demo-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/admin',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Demo Kitchen'), findsOneWidget);
      expect(gateway.authService.currentUser, isNotNull);

      // Tap logout in top bar
      final logoutBtn = find.byKey(const ValueKey('admin_logout_btn'));
      expect(logoutBtn, findsOneWidget);
      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      // Should redirect to /login and clear session
      expect(find.text('Sign in to Venue'), findsOneWidget);
      expect(gateway.authService.currentUser, isNull);
      expect(gateway.authService.currentVenueId, isNull);
    });

    testWidgets('external auth stream changes automatically trigger route guard re-evaluation', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-demo-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/admin',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Demo Kitchen'), findsOneWidget);

      // Session revoked externally (e.g. timeout or second session)
      await gateway.authService.signOut();
      await tester.pumpAndSettle();

      // Automatically re-routed to /login
      expect(find.text('Sign in to Venue'), findsOneWidget);
    });
  });
}
