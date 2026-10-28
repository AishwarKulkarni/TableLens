import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/screens/login_screen.dart';

void main() {
  group('Seam 1: LoginScreen Form & Validation Tests', () {
    late FakeTableLensGateway gateway;

    setUp(() {
      gateway = FakeTableLensGateway();
    });

    Widget createSubject({String? redirect}) {
      return MaterialApp(
        home: LoginScreen(
          authService: gateway.authService,
          redirect: redirect,
        ),
      );
    }

    testWidgets('renders all expected UI elements', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      expect(find.text('Sign in to Venue'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
      expect(find.textContaining('support@tablelens.app'), findsOneWidget);
    });

    testWidgets('validates empty email and empty password fields', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(gateway.authService.currentUser, isNull);
    });

    testWidgets('validates invalid email format', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(gateway.authService.currentUser, isNull);
    });

    testWidgets('submits valid credentials and triggers signIn on authService', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'owner@demokitchen.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(gateway.authService.currentUser?.email, 'owner@demokitchen.com');
      expect(gateway.authService.currentVenueId, 'v-demo-kitchen');
    });

    testWidgets('displays error message when signIn fails', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'wrong@venue.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpassword');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Invalid email or password'), findsOneWidget);
    });
  });
}

