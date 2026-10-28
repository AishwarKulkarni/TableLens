import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/tablelens_app.dart';

void main() {
  group('Seam 3: TableLens Router & Shell Scaffolding Smoke Tests', () {
    testWidgets('mounts /login shell without routing exceptions', (tester) async {
      final gateway = FakeTableLensGateway();

      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/login',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TableLens — Venue Login'), findsOneWidget);
    });

    testWidgets('mounts /onboarding shell for authenticated user without venue', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-new',
          email: 'chef@newcafe.com',
          venueId: null,
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/onboarding',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TableLens — Claim Your Venue'), findsOneWidget);
    });

    testWidgets('mounts /kitchen shell for authenticated owner', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/kitchen',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kitchen Dashboard (FIFO Queue)'), findsOneWidget);
    });

    testWidgets('mounts /admin dashboard with persistent navigation rail and bottom bar', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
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

      expect(find.text('TableLens Admin'), findsOneWidget);
      expect(find.text('Admin Dashboard Overview'), findsOneWidget);
      expect(find.text('Dashboard'), findsAtLeastNWidgets(1));
      expect(find.text('Menu'), findsAtLeastNWidgets(1));
      expect(find.text('Tables'), findsAtLeastNWidgets(1));
      expect(find.text('Orders'), findsAtLeastNWidgets(1));
      expect(find.text('Settings'), findsAtLeastNWidgets(1));
    });

    testWidgets('mounts nested admin subroutes /admin/menu', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          key: const ValueKey('admin-menu'),
          gateway: gateway,
          initialLocation: '/admin/menu',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Menu Management'), findsOneWidget);
    });

    testWidgets('mounts nested admin subroutes /admin/tables', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          key: const ValueKey('admin-tables'),
          gateway: gateway,
          initialLocation: '/admin/tables',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Tables & QR Management'), findsOneWidget);
    });

    testWidgets('mounts nested admin subroutes /admin/orders', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          key: const ValueKey('admin-orders'),
          gateway: gateway,
          initialLocation: '/admin/orders',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Order History & Reporting'), findsOneWidget);
    });

    testWidgets('mounts nested admin subroutes /admin/settings', (tester) async {
      final gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );

      await tester.pumpWidget(
        TableLensApp(
          key: const ValueKey('admin-settings'),
          gateway: gateway,
          initialLocation: '/admin/settings',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Venue Settings & Theming'), findsOneWidget);
    });

    testWidgets('mounts public customer AR viewer shell /v/:slug/table/:id', (tester) async {
      final gateway = FakeTableLensGateway(); // unauthenticated

      await tester.pumpWidget(
        TableLensApp(
          gateway: gateway,
          initialLocation: '/v/demo-kitchen/table/2',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AR Viewer — demo-kitchen Table 2'), findsOneWidget);
    });
  });
}
