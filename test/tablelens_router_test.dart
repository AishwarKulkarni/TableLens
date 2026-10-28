import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/router/tablelens_router.dart';

void main() {
  group('Seam 2: TableLensRouter & Guardrail Tests', () {
    testWidgets('unauthenticated visitor to /admin is redirected to /login with redirect param', (tester) async {
      final gateway = FakeTableLensGateway(); // unauthenticated by default
      final router = TableLensRouter.createRouter(
        gateway: gateway,
        initialLocation: '/admin/menu',
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final location = router.routerDelegate.currentConfiguration.uri.toString();
      expect(location, startsWith('/login'));
      expect(location, contains('redirect=%2Fadmin%2Fmenu'));
    });

    testWidgets('unauthenticated visitor to /kitchen is redirected to /login with redirect param', (tester) async {
      final gateway = FakeTableLensGateway();
      final router = TableLensRouter.createRouter(
        gateway: gateway,
        initialLocation: '/kitchen',
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final location = router.routerDelegate.currentConfiguration.uri.toString();
      expect(location, startsWith('/login'));
      expect(location, contains('redirect=%2Fkitchen'));
    });

    testWidgets('authenticated user without venue_id is redirected to /onboarding', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-new',
          email: 'chef@newcafe.com',
          venueId: null, // pending onboarding
        ),
      );

      final router = TableLensRouter.createRouter(
        gateway: gateway,
        initialLocation: '/admin',
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final location = router.routerDelegate.currentConfiguration.uri.toString();
      expect(location, '/onboarding');
    });

    testWidgets('authenticated user with venue is redirected from /login to /admin', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      final router = TableLensRouter.createRouter(
        gateway: gateway,
        initialLocation: '/login',
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final location = router.routerDelegate.currentConfiguration.uri.toString();
      expect(location, '/admin');
    });

    testWidgets('authenticated user can access /kitchen directly', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      final router = TableLensRouter.createRouter(
        gateway: gateway,
        initialLocation: '/kitchen',
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final location = router.routerDelegate.currentConfiguration.uri.toString();
      expect(location, '/kitchen');
    });

    testWidgets('public customer route /v/:venueSlug/table/:tableNumber allows unauthenticated access', (tester) async {
      final gateway = FakeTableLensGateway(); // unauthenticated
      final router = TableLensRouter.createRouter(
        gateway: gateway,
        initialLocation: '/v/demo-kitchen/table/3',
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final location = router.routerDelegate.currentConfiguration.uri.toString();
      expect(location, '/v/demo-kitchen/table/3');
    });

    test('normalizes subdomain routes into canonical path', () {
      final canonical = TableLensRouter.normalizeLocation(
        rawLocation: 'https://bistro.tablelens.app/table/2',
        rootDomain: 'tablelens.app',
      );
      expect(canonical, '/v/bistro/table/2');
    });
  });
}
