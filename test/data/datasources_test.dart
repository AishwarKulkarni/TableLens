import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/table_session_cubit.dart';
import 'package:table_lens/data/datasources/datasources.dart';
import 'package:table_lens/data/repositories/supabase_menu_repository.dart';
import 'package:table_lens/data/repositories/supabase_order_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/domain/entities/table_order.dart';

import '../helpers/fake_data_sources.dart';

void main() {
  group('SupabaseTenantResolver', () {
    test('detects valid UUIDs vs tenant slugs', () {
      expect(
        SupabaseTenantResolver.isUuid('11111111-1111-4111-8111-000000000001'),
        isTrue,
      );
      expect(SupabaseTenantResolver.isUuid('saffron-spice'), isFalse);
      expect(SupabaseTenantResolver.isUuid(''), isFalse);
    });
  });

  group('Supabase DataSources Unconfigured Guard', () {
    test('SupabaseMenuRemoteDataSource throws StateError when unconfigured', () {
      final ds = SupabaseMenuRemoteDataSource();
      expect(
        () => ds.getRestaurantProfile('saffron-spice'),
        throwsStateError,
      );
      expect(() => ds.getCategories('saffron-spice'), throwsStateError);
      expect(() => ds.getMenuItems('saffron-spice'), throwsStateError);
    });

    test('SupabaseOrderRemoteDataSource throws StateError when unconfigured', () {
      final ds = SupabaseOrderRemoteDataSource();
      expect(
        () => ds.placeOrder(
          tenantId: 'saffron-spice',
          tableNumber: '1',
          items: const [],
          totalAmount: 0,
          roundNumber: 1,
        ),
        throwsStateError,
      );
      expect(
        () => ds.getOrderHistory(tenantId: 'saffron-spice', tableNumber: '1'),
        throwsStateError,
      );
      expect(
        () => ds.sendServiceRequest(
          tenantId: 'saffron-spice',
          tableNumber: '1',
          type: 'callWaiter',
        ),
        throwsStateError,
      );
      expect(
        () => ds.cancelServiceRequest(requestId: 'req-1'),
        throwsStateError,
      );
    });
  });

  group('SupabaseMenuRepository & SupabaseOrderRepository Delegation', () {
    late FakeMenuRemoteDataSource menuDataSource;
    late FakeOrderRemoteDataSource orderDataSource;
    late SupabaseMenuRepository menuRepo;
    late SupabaseOrderRepository orderRepo;

    setUp(() {
      menuDataSource = FakeMenuRemoteDataSource();
      orderDataSource = FakeOrderRemoteDataSource();
      menuRepo = SupabaseMenuRepository(remoteDataSource: menuDataSource);
      orderRepo = SupabaseOrderRepository(remoteDataSource: orderDataSource);
    });

    tearDown(() {
      orderDataSource.dispose();
    });

    test('SupabaseMenuRepository delegates to MenuRemoteDataSource with default tenant', () async {
      final profile = await menuRepo.getRestaurantProfile();
      expect(profile.name, 'Saffron & Spice - Indian Kitchen & Tandoor');
      expect(profile.currencyCode, '₹');
      expect(profile.currencyDecimals, 0);
      expect(profile.formatPrice(495), '₹ 495');

      final categories = await menuRepo.getCategories();
      expect(categories.length, 7);
      expect(categories.map((c) => c.name), contains('Tandoor & Kebabs'));

      final items = await menuRepo.getMenuItems(searchQuery: 'biryani');
      expect(items.length, 1);
      expect(items.first.name, 'Hyderabadi Chicken Dum Biryani');
    });

    test('SupabaseOrderRepository delegates ordering, streaming, and service requests', () async {
      const dish = MenuItem(
        id: 'dish-butter-chicken',
        categoryId: 'c-special',
        name: 'Old Delhi Butter Chicken',
        description: '',
        price: 495,
        imageUrl: '',
      );
      const cartItem = CartItem(id: 'ci-1', item: dish, quantity: 2);

      final order = await orderRepo.placeOrder(
        tableNumber: '5',
        items: [cartItem],
        roundNumber: 1,
      );

      expect(order.tableNumber, '5');
      expect(order.totalAmount, 990);
      expect(order.status, OrderStatus.dispatched);

      final history = await orderRepo.getOrderHistory('5');
      expect(history.length, 1);
      expect(history.first.id, order.id);

      // Marking order paid excludes it from active table order history
      orderDataSource.simulateOrderStatusChange(
        tenantId: 'saffron-spice',
        tableNumber: '5',
        orderId: order.id,
        newStatus: 'paid',
      );
      final afterPaid = await orderRepo.getOrderHistory('5');
      expect(afterPaid, isEmpty);

      final req = await orderRepo.sendServiceRequest(
        tableNumber: '5',
        type: ServiceRequestType.callWaiter,
        reason: 'Water Refill',
      );
      expect(req.tableNumber, '5');
      expect(req.type, ServiceRequestType.callWaiter);
      expect(req.reason, 'Water Refill');
      expect(req.status, ServiceRequestStatus.pending);

      await orderRepo.cancelServiceRequest(requestId: req.id);
      final remainingRequests = await orderRepo.getServiceRequests('5');
      expect(remainingRequests, isEmpty);
    });

    test('TableSessionCubit defaults to saffron-spice', () {
      final cubit = TableSessionCubit();
      expect(cubit.state.tenantId, 'saffron-spice');
      cubit.close();
    });
  });
}
