import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/screens/admin/admin_shell_scaffold.dart';

void main() {
  group('Seam 2: AdminShellScaffold Top Bar & Session Termination Tests', () {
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

    Widget createSubject({Widget? child}) {
      return MaterialApp(
        home: AdminShellScaffold(
          authService: gateway.authService,
          child: child ?? const Text('Admin Content Body'),
        ),
      );
    }

    testWidgets('displays active venue name in the top app bar', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      // Demo Kitchen is seeded for v-demo-kitchen
      expect(find.textContaining('Demo Kitchen'), findsOneWidget);
    });

    testWidgets('provides logout button that calls signOut on authService', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      expect(gateway.authService.currentUser, isNotNull);

      final logoutBtn = find.byKey(const ValueKey('admin_logout_btn'));
      expect(logoutBtn, findsOneWidget);

      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      expect(gateway.authService.currentUser, isNull);
      expect(gateway.authService.currentVenueId, isNull);
    });
  });
}

