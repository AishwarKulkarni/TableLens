import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'application/cart_cubit.dart';
import 'application/menu_cubit.dart';
import 'application/order_cubit.dart';
import 'application/staff_auth_cubit.dart';
import 'application/staff_console_cubit.dart';
import 'application/table_session_cubit.dart';
import 'core/config/app_config.dart';
import 'core/routing/tenant_url_resolver.dart';
import 'core/url_strategy.dart';
import 'data/repositories/local_storage_cart_repository.dart';
import 'data/repositories/supabase_menu_repository.dart';
import 'data/repositories/supabase_order_repository.dart';
import 'data/repositories/supabase_staff_auth_repository.dart';
import 'data/repositories/supabase_staff_console_repository.dart';
import 'domain/repositories/cart_repository.dart';
import 'domain/repositories/menu_repository.dart';
import 'domain/repositories/order_repository.dart';
import 'domain/repositories/staff_auth_repository.dart';
import 'domain/repositories/staff_console_repository.dart';
import 'ui/atoms/app_colors.dart';
import 'ui/atoms/app_typography.dart';
import 'ui/pages/menu_page.dart';
import 'ui/pages/staff_console_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  configureAppUrlStrategy();

  final initialSession = TenantUrlResolver.resolve(Uri.base);

  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    if (initialSession.routeType != AppRouteType.staff) {
      try {
        final auth = Supabase.instance.client.auth;
        if (auth.currentSession == null) {
          await auth.signInAnonymously();
        }
      } catch (_) {}
    }
  }

  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const TableLensApp(),
    ),
  );
}

class TableLensApp extends StatelessWidget {
  final MenuRepository? menuRepository;
  final CartRepository? cartRepository;
  final OrderRepository? orderRepository;
  final StaffAuthRepository? staffAuthRepository;
  final StaffConsoleRepository? staffConsoleRepository;
  final Uri? initialUri;
  final TableSessionCubit? tableSessionCubit;

  const TableLensApp({
    super.key,
    this.menuRepository,
    this.cartRepository,
    this.orderRepository,
    this.staffAuthRepository,
    this.staffConsoleRepository,
    this.initialUri,
    this.tableSessionCubit,
  });

  String _routeNameFromUri(Uri uri) {
    final path = uri.scheme == 'file'
        ? '/'
        : (uri.path.isEmpty ? '/' : uri.path);
    final query = uri.hasQuery ? '?${uri.query}' : '';
    final fragment =
        (uri.hasFragment && uri.fragment.isNotEmpty) ? '#${uri.fragment}' : '';
    return '$path$query$fragment';
  }

  Route<dynamic> _buildRoute(
    BuildContext appContext,
    RouteSettings settings, {
    required bool syncSession,
  }) {
    final routeName = settings.name ?? '/';
    final routeUri = Uri.tryParse(routeName) ?? Uri(path: '/');
    final resolved = TenantUrlResolver.resolve(routeUri);

    if (resolved.routeType == AppRouteType.staff) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => StaffConsolePage(tenantId: resolved.tenantId),
      );
    }

    if (syncSession) {
      appContext.read<TableSessionCubit>().initializeFromUrl(
            tenant: resolved.tenantId,
            table: resolved.tableNumber,
          );
      if (resolved.tableNumber != null && resolved.tableNumber!.isNotEmpty) {
        appContext.read<CartCubit>().bindTable(resolved.tableNumber!);
        appContext.read<OrderCubit>().bindSession(
              tableNumber: resolved.tableNumber!,
              tenantId: resolved.tenantId,
            );
      }
    }

    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const MenuPage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveMenuRepo = menuRepository ?? SupabaseMenuRepository();
    final effectiveCartRepo = cartRepository ?? LocalStorageCartRepository();
    final effectiveOrderRepo = orderRepository ?? SupabaseOrderRepository();
    final effectiveStaffAuthRepo =
        staffAuthRepository ?? SupabaseStaffAuthRepository();
    final effectiveStaffConsoleRepo =
        staffConsoleRepository ?? SupabaseStaffConsoleRepository();

    final uri = initialUri ?? Uri.base;
    final initialSession = TenantUrlResolver.resolve(uri);
    final initialTable = initialSession.tableNumber;
    final initialTenant = initialSession.tenantId;
    final effectiveInitialRoute = _routeNameFromUri(uri);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MenuRepository>.value(value: effectiveMenuRepo),
        RepositoryProvider<CartRepository>.value(value: effectiveCartRepo),
        RepositoryProvider<OrderRepository>.value(value: effectiveOrderRepo),
        RepositoryProvider<StaffAuthRepository>.value(
          value: effectiveStaffAuthRepo,
        ),
        RepositoryProvider<StaffConsoleRepository>.value(
          value: effectiveStaffConsoleRepo,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<TableSessionCubit>(
            create: (_) {
              if (tableSessionCubit != null) return tableSessionCubit!;
              final cubit = TableSessionCubit();
              if (initialSession.routeType == AppRouteType.menu) {
                if (initialTable != null ||
                    uri.queryParameters.containsKey('tenant') ||
                    (uri.scheme != 'file' && uri.pathSegments.isNotEmpty)) {
                  cubit.initializeFromUrl(
                    tenant: initialTenant,
                    table: initialTable,
                  );
                } else {
                  cubit.restoreSavedSession().then((restored) {
                    if (!restored) {
                      cubit.initializeFromUrl(
                        tenant: initialTenant,
                        table: initialTable,
                      );
                    }
                  });
                }
              }
              return cubit;
            },
          ),
          BlocProvider<MenuCubit>(
            create: (ctx) => MenuCubit(ctx.read<MenuRepository>()),
          ),
          BlocProvider<CartCubit>(
            create: (ctx) {
              final cubit = CartCubit(ctx.read<CartRepository>());
              if (initialTable != null && initialTable.isNotEmpty) {
                cubit.bindTable(initialTable);
              }
              return cubit;
            },
          ),
          BlocProvider<OrderCubit>(
            create: (ctx) {
              final cubit = OrderCubit(ctx.read<OrderRepository>());
              if (initialTable != null && initialTable.isNotEmpty) {
                cubit.bindSession(
                  tableNumber: initialTable,
                  tenantId: initialTenant,
                );
              }
              return cubit;
            },
          ),
          BlocProvider<StaffAuthCubit>(
            create: (ctx) => StaffAuthCubit(ctx.read<StaffAuthRepository>()),
          ),
          BlocProvider<StaffConsoleCubit>(
            create: (ctx) =>
                StaffConsoleCubit(ctx.read<StaffConsoleRepository>()),
          ),
        ],
        child: Builder(
          builder: (appContext) => MaterialApp(
            locale: DevicePreview.locale(context),
            builder: DevicePreview.appBuilder,
            title: 'TableLens - Menu',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.menuAccent,
                primary: AppColors.menuAccent,
                surface: AppColors.menuSurface,
              ),
              scaffoldBackgroundColor: AppColors.menuCanvas,
              fontFamily: AppTypography.bodyFamily,
              textTheme: AppTypography.textTheme,
            ),
            initialRoute: effectiveInitialRoute,
            onGenerateInitialRoutes: (initialRouteName) => [
              _buildRoute(
                appContext,
                RouteSettings(name: initialRouteName),
                syncSession: false,
              ),
            ],
            onGenerateRoute: (settings) => _buildRoute(
              appContext,
              settings,
              syncSession: true,
            ),
          ),
        ),
      ),
    );
  }
}
