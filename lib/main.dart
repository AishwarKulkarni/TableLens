<<<<<<< HEAD
import 'package:ar_menu/core/gateway/tablelens_gateway.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/gateway/fake_tablelens_gateway.dart';
import 'core/gateway/supabase_tablelens_gateway.dart';
import 'core/presentation/tablelens_app.dart';
import 'core/router/url_strategy_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );
  // If credentials are provided, connect to Supabase; otherwise fall back to Fake Gateway
  final gateway = (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty)
      ? await _createSupabaseGateway(supabaseUrl, supabaseAnonKey)
      : FakeTableLensGateway();
  runApp(TableLensApp(gateway: gateway));
}

Future<TableLensGateway> _createSupabaseGateway(
    String url, String anonKey) async {
  await Supabase.initialize(
    url: url,
    publishableKey: anonKey,
  );
  return SupabaseTableLensGateway(client: Supabase.instance.client);
=======
import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'application/cart_cubit.dart';
import 'application/menu_cubit.dart';
import 'application/order_cubit.dart';
import 'application/table_session_cubit.dart';
import 'core/url_strategy.dart';
import 'data/repositories/local_storage_cart_repository.dart';
import 'data/repositories/mock_menu_repository.dart';
import 'data/repositories/mock_order_repository.dart';
import 'domain/repositories/cart_repository.dart';
import 'domain/repositories/menu_repository.dart';
import 'domain/repositories/order_repository.dart';
import 'ui/atoms/app_colors.dart';
import 'ui/pages/menu_page.dart';

void main() {
  DevicePreview.enable();
  configureAppUrlStrategy();
  runApp(const TableLensApp());
}

class TableLensApp extends StatelessWidget {
  final MenuRepository? menuRepository;
  final CartRepository? cartRepository;
  final OrderRepository? orderRepository;

  const TableLensApp({
    super.key,
    this.menuRepository,
    this.cartRepository,
    this.orderRepository,
  });

  String? _resolveInitialTable() {
    try {
      final uri = Uri.base;
      if (uri.queryParameters.containsKey('table')) {
        return uri.queryParameters['table'];
      }
      final segments = uri.pathSegments;
      final tableIdx = segments.indexOf('table');
      if (tableIdx >= 0 && tableIdx + 1 < segments.length) {
        return segments[tableIdx + 1];
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveMenuRepo = menuRepository ?? MockMenuRepository();
    final effectiveCartRepo = cartRepository ?? LocalStorageCartRepository();
    final effectiveOrderRepo = orderRepository ?? MockOrderRepository();
    final initialTable = _resolveInitialTable();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MenuRepository>.value(value: effectiveMenuRepo),
        RepositoryProvider<CartRepository>.value(value: effectiveCartRepo),
        RepositoryProvider<OrderRepository>.value(value: effectiveOrderRepo),
      ],
      child: MultiBlocProvider(
      providers: [
        BlocProvider<TableSessionCubit>(
          create: (_) => TableSessionCubit()..initializeFromUrl(initialTable),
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
              cubit.loadOrderHistory(initialTable);
            }
            return cubit;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Kitchen 14 - Menu',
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
>>>>>>> a9b5120 (Changed App Name)
}
