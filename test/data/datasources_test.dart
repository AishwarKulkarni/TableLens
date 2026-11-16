import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/data/datasources/datasources.dart';
import 'package:table_lens/data/dtos/dtos.dart';
import 'package:table_lens/data/repositories/mock_menu_repository.dart';
import 'package:table_lens/data/repositories/mock_order_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/service_request.dart';

void main() {
  group('MockMenuRemoteDataSource & Dual Tenant Fixtures', () {
    late MockMenuRemoteDataSource dataSource;

    setUp(() {
      dataSource = MockMenuRemoteDataSource(latency: Duration.zero);
    });

    test('fetches restaurant profile for kitchen-14', () async {
      final profile = await dataSource.getRestaurantProfile('kitchen-14');
      expect(profile.id, 'kitchen-14');
      expect(profile.name, 'Kitchen 14');
      expect(profile.currencyCode, 'KD');
      expect(profile.currencyDecimals, 3);
      expect(profile.location, contains('Kuwait'));
      expect(profile.isVerified, true);
    });

    test('fetches restaurant profile for sakura-bistro', () async {
      final profile = await dataSource.getRestaurantProfile('sakura-bistro');
      expect(profile.id, 'sakura-bistro');
      expect(profile.name, 'Sakura Bistro');
      expect(profile.currencyCode, 'USD');
      expect(profile.currencyDecimals, 2);
      expect(profile.location, contains('Seattle'));
      expect(profile.isVerified, true);
    });

    test('falls back to default tenant for unknown tenant id', () async {
      final profile = await dataSource.getRestaurantProfile('unknown-client');
      expect(profile.id, 'kitchen-14');
      expect(profile.name, 'Kitchen 14');
    });

    test('fetches distinct categories for kitchen-14 vs sakura-bistro', () async {
      final kitchenCategories = await dataSource.getCategories('kitchen-14');
      final sakuraCategories = await dataSource.getCategories('sakura-bistro');

      expect(kitchenCategories.map((c) => c.name), contains('Recommend'));
      expect(kitchenCategories.map((c) => c.name), contains('Pizza'));

      expect(sakuraCategories.map((c) => c.name), contains('Ramen'));
      expect(sakuraCategories.map((c) => c.name), contains('Sushi & Rolls'));
      expect(sakuraCategories.map((c) => c.name), contains('Bento Boxes'));
    });

    test('fetches and filters menu items for sakura-bistro by category', () async {
      final ramenItems = await dataSource.getMenuItems(
        'sakura-bistro',
        categoryId: 'c-ramen',
      );
      expect(ramenItems.isNotEmpty, true);
      for (final item in ramenItems) {
        expect(item.categoryId, 'c-ramen');
      }
      expect(ramenItems.any((i) => i.name.contains('Ramen')), true);
    });

    test('fetches and filters menu items by search query', () async {
      final searchResults = await dataSource.getMenuItems(
        'sakura-bistro',
        searchQuery: 'salmon',
      );
      expect(searchResults.length, 1);
      expect(searchResults.first.name, 'Salmon Nigiri Set');
    });
  });

  group('MockOrderRemoteDataSource', () {
    late MockOrderRemoteDataSource orderDataSource;

    setUp(() {
      orderDataSource = MockOrderRemoteDataSource(latency: Duration.zero);
    });

    tearDown(() {
      orderDataSource.dispose();
    });

    test('places order, stores in history, and emits to watch stream', () async {
      final orderStream = orderDataSource.watchOrders(
        tenantId: 'sakura-bistro',
        tableNumber: '7',
      );

      final items = [
        const OrderItemDto(
          id: 'item-1',
          itemName: 'Tonkotsu Ramen',
          unitPrice: 16.50,
          quantity: 2,
        ),
      ];

      final orderFuture = orderStream.first;

      final placedOrder = await orderDataSource.placeOrder(
        tenantId: 'sakura-bistro',
        tableNumber: '7',
        items: items,
        totalAmount: 33.00,
        roundNumber: 1,
      );

      expect(placedOrder.tenantId, 'sakura-bistro');
      expect(placedOrder.tableNumber, '7');
      expect(placedOrder.totalAmount, 33.00);

      final streamOrders = await orderFuture;
      expect(streamOrders.length, 1);
      expect(streamOrders.first.id, placedOrder.id);

      final history = await orderDataSource.getOrderHistory(
        tenantId: 'sakura-bistro',
        tableNumber: '7',
      );
      expect(history.length, 1);
      expect(history.first.totalAmount, 33.00);
    });

    test('sends and records service requests', () async {
      final request = await orderDataSource.sendServiceRequest(
        tenantId: 'sakura-bistro',
        tableNumber: '5',
        type: 'requestCheck',
      );

      expect(request.tenantId, 'sakura-bistro');
      expect(request.tableNumber, '5');
      expect(request.type, 'requestCheck');
      expect(request.status, 'pending');
    });

    test('simulates asynchronous status transitions (dispatched -> inPreparation -> served)', () async {
      final fastDataSource = MockOrderRemoteDataSource(
        latency: Duration.zero,
        preparationDelay: const Duration(milliseconds: 20),
        servedDelay: const Duration(milliseconds: 20),
      );

      final stream = fastDataSource.watchOrders(
        tenantId: 'kitchen-14',
        tableNumber: '3',
      );

      final emissions = <List<OrderDto>>[];
      final sub = stream.listen(emissions.add);

      final placed = await fastDataSource.placeOrder(
        tenantId: 'kitchen-14',
        tableNumber: '3',
        items: const [
          OrderItemDto(
            id: 'item-1',
            itemName: 'Burger',
            unitPrice: 5.0,
            quantity: 1,
          ),
        ],
        totalAmount: 5.0,
        roundNumber: 1,
      );

      expect(placed.status, 'dispatched');

      await Future.delayed(const Duration(milliseconds: 60));

      expect(emissions.length, greaterThanOrEqualTo(3));
      expect(emissions[0].first.status, 'dispatched');
      expect(emissions[1].first.status, 'inPreparation');
      expect(emissions[2].first.status, 'served');

      await sub.cancel();
      fastDataSource.dispose();
    });
  });

  group('Supabase Stubs', () {
    test('SupabaseMenuRemoteDataSource throws UnimplementedError', () {
      final ds = SupabaseMenuRemoteDataSource();
      expect(() => ds.getRestaurantProfile('kitchen-14'), throwsUnimplementedError);
      expect(() => ds.getCategories('kitchen-14'), throwsUnimplementedError);
      expect(() => ds.getMenuItems('kitchen-14'), throwsUnimplementedError);
    });

    test('SupabaseOrderRemoteDataSource throws UnimplementedError', () {
      final ds = SupabaseOrderRemoteDataSource();
      expect(
        () => ds.placeOrder(
          tenantId: 't',
          tableNumber: '1',
          items: const [],
          totalAmount: 0,
          roundNumber: 1,
        ),
        throwsUnimplementedError,
      );
      expect(
        () => ds.getOrderHistory(tenantId: 't', tableNumber: '1'),
        throwsUnimplementedError,
      );
      expect(
        () => ds.watchOrders(tenantId: 't', tableNumber: '1'),
        throwsUnimplementedError,
      );
      expect(
        () => ds.sendServiceRequest(tenantId: 't', tableNumber: '1', type: 'callWaiter'),
        throwsUnimplementedError,
      );
    });
  });

  group('MockMenuRepository & MockOrderRepository Delegation', () {
    late MockMenuRemoteDataSource menuDataSource;
    late MockOrderRemoteDataSource orderDataSource;
    late MockMenuRepository menuRepo;
    late MockOrderRepository orderRepo;

    setUp(() {
      menuDataSource = MockMenuRemoteDataSource(latency: Duration.zero);
      orderDataSource = MockOrderRemoteDataSource(latency: Duration.zero);
      menuRepo = MockMenuRepository(remoteDataSource: menuDataSource);
      orderRepo = MockOrderRepository(remoteDataSource: orderDataSource);
    });

    tearDown(() {
      orderDataSource.dispose();
    });

    test('MenuRepository delegates to MenuRemoteDataSource with tenantId', () async {
      final profile = await menuRepo.getRestaurantProfile(tenantId: 'sakura-bistro');
      expect(profile.name, 'Sakura Bistro');
      expect(profile.currencyCode, 'USD');
      expect(profile.formatPrice(12.5), 'USD 12.50');

      final categories = await menuRepo.getCategories(tenantId: 'sakura-bistro');
      expect(categories.any((c) => c.name == 'Sushi & Rolls'), true);

      final items = await menuRepo.getMenuItems(tenantId: 'sakura-bistro');
      expect(items.any((i) => i.name == 'Tonkotsu Ramen'), true);
    });

    test('OrderRepository delegates to OrderRemoteDataSource with tenantId', () async {
      final cartItem = CartItem(
        id: 'ci-1',
        item: const MenuItem(
          id: 'item-tonkotsu-ramen',
          categoryId: 'c-ramen',
          name: 'Tonkotsu Ramen',
          description: '',
          price: 16.50,
          imageUrl: '',
        ),
        quantity: 2,
      );

      final order = await orderRepo.placeOrder(
        tableNumber: '12',
        items: [cartItem],
        roundNumber: 1,
        tenantId: 'sakura-bistro',
      );

      expect(order.tableNumber, '12');
      expect(order.totalAmount, 33.00);

      final history = await orderRepo.getOrderHistory(
        '12',
        tenantId: 'sakura-bistro',
      );
      expect(history.length, 1);
      expect(history.first.id, order.id);

      final req = await orderRepo.sendServiceRequest(
        tableNumber: '12',
        type: ServiceRequestType.callWaiter,
        tenantId: 'sakura-bistro',
      );
      expect(req.tableNumber, '12');
      expect(req.type, ServiceRequestType.callWaiter);
    });
  });
}
