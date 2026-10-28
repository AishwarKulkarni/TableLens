import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/url_constants.dart';
import '../gateway/tablelens_gateway.dart';
import '../utils/table_url_service.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/onboarding_screen.dart';
import '../presentation/screens/kitchen_dashboard_screen.dart';
import '../presentation/screens/customer_ar_viewer_screen.dart';
import '../presentation/screens/admin/admin_shell_scaffold.dart';
import '../presentation/screens/admin/admin_dashboard_screen.dart';
import '../presentation/screens/admin/admin_menu_screen.dart';
import '../presentation/screens/admin/admin_tables_screen.dart';
import '../presentation/screens/admin/admin_orders_screen.dart';
import '../presentation/screens/admin/admin_settings_screen.dart';

/// Adapter converting a broadcast stream of auth changes into a [Listenable] for [GoRouter].
class _AuthRefreshNotifier extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  _AuthRefreshNotifier(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Central application router configuring GoRouter with path URL strategy,
/// hybrid subdomain normalization, and role-based route guards.
class TableLensRouter {
  TableLensRouter._();

  /// Normalizes incoming browser URLs into the canonical path format
  /// `/v/{slug}/table/{number}` using [TableUrlService].
  static String normalizeLocation({
    required String rawLocation,
    String rootDomain = UrlConstants.defaultBaseUrl,
  }) {
    return TableUrlService.normalizeToCanonicalPath(rawLocation, rootDomain: rootDomain);
  }

  /// Creates and configures the core [GoRouter] instance.
  static GoRouter createRouter({
    required TableLensGateway gateway,
    String? initialLocation,
    String rootDomain = UrlConstants.defaultBaseUrl,
    Listenable? refreshListenable,
  }) {
    final startLocation = initialLocation != null
        ? normalizeLocation(rawLocation: initialLocation, rootDomain: rootDomain)
        : '/';

    final effectiveRefreshListenable = refreshListenable ??
        _AuthRefreshNotifier(gateway.authService.authStateChanges);

    return GoRouter(
      initialLocation: startLocation,
      refreshListenable: effectiveRefreshListenable,
      redirect: (BuildContext context, GoRouterState state) {
        final user = gateway.authService.currentUser;
        final venueId = gateway.authService.currentVenueId;
        final path = state.uri.path;

        // 1. Customer table routes are completely public
        if (path.startsWith(UrlConstants.venuePathPrefix)) {
          return null;
        }

        // 2. Unauthenticated visitor handling
        if (user == null) {
          if (path.startsWith('/admin') || path == '/kitchen' || path == '/onboarding') {
            final target = state.uri.toString();
            return '/login?redirect=${Uri.encodeComponent(target)}';
          }
          if (path == '/') {
            return '/login';
          }
          return null;
        }

        // 3. Authenticated user without venue -> redirect to onboarding
        if (venueId == null) {
          if (path != '/onboarding') {
            return '/onboarding';
          }
          return null;
        }

        // 4. Authenticated owner visiting login or onboarding -> redirect to /admin
        if (path == '/login' || path == '/onboarding' || path == '/') {
          return '/admin';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) {
            final redirect = state.uri.queryParameters['redirect'];
            return LoginScreen(
              redirect: redirect,
              authService: gateway.authService,
            );
          },
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => OnboardingScreen(authService: gateway.authService),
        ),
        GoRoute(
          path: '/kitchen',
          builder: (context, state) => const KitchenDashboardScreen(),
        ),
        GoRoute(
          path: '/v/:venueSlug/table/:tableNumber',
          builder: (context, state) {
            final venueSlug = state.pathParameters['venueSlug'] ?? '';
            final tableNumberStr = state.pathParameters['tableNumber'] ?? '1';
            final tableNumber = int.tryParse(tableNumberStr) ?? 1;
            return CustomerArViewerScreen(
              venueSlug: venueSlug,
              tableNumber: tableNumber,
            );
          },
        ),
        ShellRoute(
          builder: (context, state, child) {
            return AdminShellScaffold(
              authService: gateway.authService,
              child: child,
            );
          },
          routes: [
            GoRoute(
              path: '/admin',
              builder: (context, state) => const AdminDashboardScreen(),
            ),
            GoRoute(
              path: '/admin/menu',
              builder: (context, state) => const AdminMenuScreen(),
            ),
            GoRoute(
              path: '/admin/tables',
              builder: (context, state) => const AdminTablesScreen(),
            ),
            GoRoute(
              path: '/admin/orders',
              builder: (context, state) => const AdminOrdersScreen(),
            ),
            GoRoute(
              path: '/admin/settings',
              builder: (context, state) => const AdminSettingsScreen(),
            ),
          ],
        ),
      ],
    );
  }
}

