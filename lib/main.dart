import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'application/cart_cubit.dart';
import 'application/favorites_cubit.dart';
import 'application/menu_cubit.dart';
import 'application/order_cubit.dart';
import 'application/table_session_cubit.dart';
import 'core/config/app_config.dart';
import 'core/routing/tenant_url_resolver.dart';
import 'core/url_strategy.dart';
import 'data/repositories/local_storage_cart_repository.dart';
import 'data/repositories/supabase_menu_repository.dart';
import 'data/repositories/supabase_order_repository.dart';
import 'domain/repositories/cart_repository.dart';
import 'domain/repositories/menu_repository.dart';
import 'domain/repositories/order_repository.dart';
import 'ui/atoms/app_colors.dart';
import 'ui/pages/menu_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureAppUrlStrategy();

  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    try {
      final auth = Supabase.instance.client.auth;
      if (auth.currentSession == null) {
        await auth.signInAnonymously();
      }
    } catch (_) {
      // Guest session will be retried when dispatching orders or service requests.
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
  final Uri? initialUri;
  final TableSessionCubit? tableSessionCubit;

  const TableLensApp({
    super.key,
    this.menuRepository,
    this.cartRepository,
    this.orderRepository,
    this.initialUri,
    this.tableSessionCubit,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveMenuRepo = menuRepository ?? SupabaseMenuRepository();
    final effectiveCartRepo = cartRepository ?? LocalStorageCartRepository();
    final effectiveOrderRepo = orderRepository ?? SupabaseOrderRepository();
    final uri = initialUri ?? Uri.base;
    final initialSession = TenantUrlResolver.resolve(uri);
    final initialTable = initialSession.tableNumber;
    final initialTenant = initialSession.tenantId;

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MenuRepository>.value(value: effectiveMenuRepo),
        RepositoryProvider<CartRepository>.value(value: effectiveCartRepo),
        RepositoryProvider<OrderRepository>.value(value: effectiveOrderRepo),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<TableSessionCubit>(
            create: (_) {
              if (tableSessionCubit != null) return tableSessionCubit!;
              final cubit = TableSessionCubit();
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
          BlocProvider<FavoritesCubit>(
            create: (ctx) => FavoritesCubit(initialTable ?? '0'),
          ),
        ],
        child: MaterialApp(
          locale: DevicePreview.locale(context),
          builder: DevicePreview.appBuilder,
          title: 'TableLens - Menu',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primary,
              primary: AppColors.primary,
              surface: AppColors.surface,
            ),
            scaffoldBackgroundColor: AppColors.background,
            fontFamily: 'Roboto',
          ),
          home: const MenuPage(),
        ),
      ),
    );
  }
}
