import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/table_session_cubit.dart';
import 'package:table_lens/data/datasources/datasources.dart';
import 'package:table_lens/data/dtos/dtos.dart';
import 'package:table_lens/data/repositories/supabase_menu_repository.dart';
import 'package:table_lens/data/repositories/supabase_order_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_auth_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_console_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/dish_modifier.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/domain/entities/staff_user.dart';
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

    test('SupabaseStaffRemoteDataSource throws StateError when unconfigured', () async {
      final ds = SupabaseStaffRemoteDataSource();
      expect(() => ds.restoreSession(), throwsStateError);
      expect(
        () => ds.signIn(email: 'chef@saffronspice.in', password: 'secret'),
        throwsStateError,
      );
      expect(() => ds.signOut(), throwsStateError);
      expect(
        () => ds.advanceOrderStatus(
          orderId: 'ord-1',
          nextStatus: 'in_preparation',
        ),
        throwsStateError,
      );
      expect(
        () => ds.triageServiceRequest(
          requestId: 'req-1',
          nextStatus: 'acknowledged',
        ),
        throwsStateError,
      );
      expect(
        () => ds.settleTable(tenantId: 'saffron-spice', tableNumber: '4'),
        throwsStateError,
      );
      await expectLater(
        ds.watchActiveOrders(tenantId: 'saffron-spice'),
        emitsError(isStateError),
      );
      await expectLater(
        ds.watchActiveServiceRequests(tenantId: 'saffron-spice'),
        emitsError(isStateError),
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

    test('cancelServiceRequest enforces pending-only status', () async {
      final pendingReq = await orderRepo.sendServiceRequest(
        tableNumber: '6',
        type: ServiceRequestType.callWaiter,
        reason: 'Napkins',
      );
      await orderRepo.cancelServiceRequest(requestId: pendingReq.id);

      expect(
        () => orderRepo.cancelServiceRequest(requestId: pendingReq.id),
        throwsStateError,
      );

      final ackReq = await orderRepo.sendServiceRequest(
        tableNumber: '6',
        type: ServiceRequestType.requestCheck,
      );
      orderDataSource.simulateServiceRequestStatusChange(
        tenantId: 'saffron-spice',
        tableNumber: '6',
        requestId: ackReq.id,
        newStatus: 'acknowledged',
      );
      expect(
        () => orderRepo.cancelServiceRequest(requestId: ackReq.id),
        throwsStateError,
      );

      orderDataSource.simulateServiceRequestStatusChange(
        tenantId: 'saffron-spice',
        tableNumber: '6',
        requestId: ackReq.id,
        newStatus: 'completed',
      );
      expect(
        () => orderRepo.cancelServiceRequest(requestId: ackReq.id),
        throwsStateError,
      );
    });
  });

  group('Server-Side Order Pricing & Validation (FakeOrderRemoteDataSource)', () {
    late FakeMenuRemoteDataSource menuDataSource;
    late FakeOrderRemoteDataSource orderDataSource;
    late SupabaseOrderRepository orderRepo;

    setUp(() {
      menuDataSource = FakeMenuRemoteDataSource(
        unavailableItemIds: {'dish-gulab-jamun'},
      );
      orderDataSource = FakeOrderRemoteDataSource(menuDataSource: menuDataSource);
      orderRepo = SupabaseOrderRepository(remoteDataSource: orderDataSource);
    });

    tearDown(() {
      orderDataSource.dispose();
    });

    test('computes authoritative unitPrice and totalAmount ignoring tampered client values', () async {
      const tamperedButterChicken = MenuItem(
        id: 'dish-butter-chicken',
        categoryId: 'c-special',
        name: 'Tampered Name',
        description: '',
        price: 1.0,
        imageUrl: '',
      );
      const tamperedCartItem = CartItem(
        id: 'ci-tampered',
        item: tamperedButterChicken,
        quantity: 2,
        selectedModifiers: [
          SelectedModifier(
            groupId: 'mg-bc-spice',
            groupName: 'Spice Level',
            optionId: 'mo-bc-extra-spicy',
            optionName: 'Extra Spicy',
            priceDelta: 0.0,
          ),
          SelectedModifier(
            groupId: 'mg-bc-portion',
            groupName: 'Portion Size',
            optionId: 'mo-bc-family',
            optionName: 'Tampered Family',
            priceDelta: -50.0,
          ),
          SelectedModifier(
            groupId: 'mg-bc-addons',
            groupName: 'Add-Ons',
            optionId: 'mo-bc-gravy',
            optionName: 'Extra Gravy',
            priceDelta: 0.0,
          ),
        ],
      );

      final order = await orderRepo.placeOrder(
        tableNumber: '4',
        items: [tamperedCartItem],
        roundNumber: 1,
      );

      // Authoritative: 495 (base) + 0 (Extra Spicy) + 180 (Family Bowl) + 60 (Extra Gravy) = 735 * 2 = 1470
      expect(order.totalAmount, 1470.0);
      expect(order.items.single.item.name, 'Old Delhi Butter Chicken');
      expect(order.items.single.unitPrice, 735.0);
      expect(order.items.single.totalPrice, 1470.0);
      expect(
        order.items.single.selectedModifiers.map((m) => m.optionName),
        ['Extra Spicy', 'Family Bowl', 'Extra Makhani Gravy'],
      );
    });

    test('rejects unavailable dish, unknown dish, invalid quantity, and missing required modifiers', () async {
      const unavailableDish = CartItem(
        id: 'ci-unavail',
        item: MenuItem(
          id: 'dish-gulab-jamun',
          categoryId: 'c-desserts',
          name: 'Warm Gulab Jamun with Rabri',
          description: '',
          price: 225,
          imageUrl: '',
        ),
        quantity: 1,
      );
      expect(
        () => orderRepo.placeOrder(
          tableNumber: '2',
          items: [unavailableDish],
          roundNumber: 1,
        ),
        throwsStateError,
      );

      const unknownDish = CartItem(
        id: 'ci-unknown',
        item: MenuItem(
          id: 'dish-does-not-exist',
          categoryId: 'c-special',
          name: 'Ghost Dish',
          description: '',
          price: 100,
          imageUrl: '',
        ),
        quantity: 1,
      );
      expect(
        () => orderRepo.placeOrder(
          tableNumber: '2',
          items: [unknownDish],
          roundNumber: 1,
        ),
        throwsStateError,
      );

      const butterChicken = MenuItem(
        id: 'dish-butter-chicken',
        categoryId: 'c-special',
        name: 'Old Delhi Butter Chicken',
        description: '',
        price: 495,
        imageUrl: '',
      );
      const validModifiers = [
        SelectedModifier(
          groupId: 'mg-bc-spice',
          groupName: 'Spice Level',
          optionId: 'mo-bc-classic',
          optionName: 'Classic',
        ),
        SelectedModifier(
          groupId: 'mg-bc-portion',
          groupName: 'Portion Size',
          optionId: 'mo-bc-regular',
          optionName: 'Regular',
        ),
      ];

      expect(
        () => orderRepo.placeOrder(
          tableNumber: '2',
          items: [
            const CartItem(
              id: 'ci-zero',
              item: butterChicken,
              quantity: 0,
              selectedModifiers: validModifiers,
            ),
          ],
          roundNumber: 1,
        ),
        throwsStateError,
      );
      expect(
        () => orderRepo.placeOrder(
          tableNumber: '2',
          items: [
            const CartItem(
              id: 'ci-over',
              item: butterChicken,
              quantity: 100,
              selectedModifiers: validModifiers,
            ),
          ],
          roundNumber: 1,
        ),
        throwsStateError,
      );

      // Missing required Portion Size modifier
      expect(
        () => orderRepo.placeOrder(
          tableNumber: '2',
          items: [
            const CartItem(
              id: 'ci-missing-mod',
              item: butterChicken,
              quantity: 1,
              selectedModifiers: [
                SelectedModifier(
                  groupId: 'mg-bc-spice',
                  groupName: 'Spice Level',
                  optionId: 'mo-bc-classic',
                  optionName: 'Classic',
                ),
              ],
            ),
          ],
          roundNumber: 1,
        ),
        throwsStateError,
      );

      // Duplicate modifier option rejected
      expect(
        () => orderRepo.placeOrder(
          tableNumber: '2',
          items: [
            const CartItem(
              id: 'ci-dup-mod',
              item: butterChicken,
              quantity: 1,
              selectedModifiers: [
                SelectedModifier(
                  groupId: 'mg-bc-spice',
                  groupName: 'Spice Level',
                  optionId: 'mo-bc-classic',
                  optionName: 'Classic',
                ),
                SelectedModifier(
                  groupId: 'mg-bc-spice',
                  groupName: 'Spice Level',
                  optionId: 'mo-bc-classic',
                  optionName: 'Classic',
                ),
                SelectedModifier(
                  groupId: 'mg-bc-portion',
                  groupName: 'Portion Size',
                  optionId: 'mo-bc-regular',
                  optionName: 'Regular',
                ),
              ],
            ),
          ],
          roundNumber: 1,
        ),
        throwsStateError,
      );
    });
  });

  group('SupabaseStaffAuthRepository & SupabaseStaffConsoleRepository Delegation', () {
    late FakeOrderRemoteDataSource orderDataSource;
    late FakeStaffRemoteDataSource staffDataSource;
    late SupabaseStaffAuthRepository authRepo;
    late SupabaseStaffConsoleRepository consoleRepo;

    setUp(() {
      orderDataSource = FakeOrderRemoteDataSource();
      staffDataSource = FakeStaffRemoteDataSource(
        orderDataSource: orderDataSource,
      );
      authRepo = SupabaseStaffAuthRepository(remoteDataSource: staffDataSource);
      consoleRepo =
          SupabaseStaffConsoleRepository(remoteDataSource: staffDataSource);
    });

    tearDown(() {
      staffDataSource.dispose();
      orderDataSource.dispose();
    });

    test('signIn, restoreSession, and signOut enforce credentials and tenant isolation', () async {
      expect(await authRepo.restoreSession(), isNull);

      expect(
        () => authRepo.signIn(
          email: 'chef@saffronspice.in',
          password: 'wrong-password',
        ),
        throwsStateError,
      );

      expect(
        () => authRepo.signIn(
          email: 'chef@saffronspice.in',
          password: 'password123',
          tenantId: 'other-tenant',
        ),
        throwsStateError,
      );

      final signedIn = await authRepo.signIn(
        email: 'chef@saffronspice.in',
        password: 'password123',
        tenantId: 'saffron-spice',
      );
      expect(signedIn.displayName, 'Chef Aarav');
      expect(signedIn.role, StaffRole.manager);
      expect(signedIn.tenantSlug, 'saffron-spice');

      final restored = await authRepo.restoreSession(tenantId: 'saffron-spice');
      expect(restored, equals(signedIn));
      expect(await authRepo.restoreSession(tenantId: 'other-tenant'), isNull);

      await authRepo.signOut();
      expect(await authRepo.restoreSession(), isNull);
    });

    test('watchActiveOrders, advanceOrderStatus, watchActiveServiceRequests, triageServiceRequest, and settleTable work end-to-end', () async {
      final t1 = DateTime.parse('2026-12-09T10:00:00.000Z');
      final t2 = DateTime.parse('2026-12-09T10:05:00.000Z');
      final t3 = DateTime.parse('2026-12-09T10:02:00.000Z');

      staffDataSource.seedOrder(
        OrderDto(
          id: 'ord-t4-r1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '4',
          status: 'dispatched',
          totalAmount: 495,
          roundNumber: 1,
          createdAt: t1,
          items: const [
            OrderItemDto(
              id: 'oi-1',
              orderId: 'ord-t4-r1',
              menuItemId: 'dish-butter-chicken',
              itemName: 'Old Delhi Butter Chicken',
              unitPrice: 495,
              quantity: 1,
            ),
          ],
        ),
      );
      staffDataSource.seedOrder(
        OrderDto(
          id: 'ord-t4-r2',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '4',
          status: 'served',
          totalAmount: 115,
          roundNumber: 2,
          createdAt: t2,
          items: const [],
        ),
      );
      staffDataSource.seedOrder(
        OrderDto(
          id: 'ord-t8-r1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '8',
          status: 'dispatched',
          totalAmount: 225,
          roundNumber: 1,
          createdAt: t3,
          items: const [],
        ),
      );

      final initialOrders =
          await consoleRepo.watchActiveOrders(tenantId: 'saffron-spice').first;
      expect(
        initialOrders.map((o) => o.id),
        ['ord-t4-r1', 'ord-t8-r1', 'ord-t4-r2'],
      );

      // Invalid jump from dispatched -> served throws StateError
      expect(
        () => consoleRepo.advanceOrderStatus(
          orderId: 'ord-t4-r1',
          nextStatus: OrderStatus.served,
        ),
        throwsStateError,
      );

      final preparing = await consoleRepo.advanceOrderStatus(
        orderId: 'ord-t4-r1',
        nextStatus: OrderStatus.inPreparation,
      );
      expect(preparing.status, OrderStatus.inPreparation);

      final served = await consoleRepo.advanceOrderStatus(
        orderId: 'ord-t4-r1',
        nextStatus: OrderStatus.served,
      );
      expect(served.status, OrderStatus.served);

      // Service requests ordered by recency descending
      staffDataSource.seedServiceRequest(
        ServiceRequestDto(
          id: 'req-waiter',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '4',
          type: 'callWaiter',
          reason: 'Extra plates',
          status: 'pending',
          createdAt: t1,
        ),
      );
      staffDataSource.seedServiceRequest(
        ServiceRequestDto(
          id: 'req-bill',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '4',
          type: 'requestCheck',
          status: 'pending',
          createdAt: t2,
        ),
      );

      final activeReqs = await consoleRepo
          .watchActiveServiceRequests(tenantId: 'saffron-spice')
          .first;
      expect(activeReqs.map((r) => r.id), ['req-bill', 'req-waiter']);

      final acked = await consoleRepo.triageServiceRequest(
        requestId: 'req-waiter',
        nextStatus: ServiceRequestStatus.acknowledged,
      );
      expect(acked.status, ServiceRequestStatus.acknowledged);

      // Settle table 4 atomically marks its 2 open orders paid and completes req-bill
      final settledCount = await consoleRepo.settleTable(
        tenantId: 'saffron-spice',
        tableNumber: '4',
        billRequestId: 'req-bill',
      );
      expect(settledCount, 2);

      // Trying to settle again with the already-closed bill request fails
      expect(
        () => consoleRepo.settleTable(
          tenantId: 'saffron-spice',
          tableNumber: '4',
          billRequestId: 'req-bill',
        ),
        throwsStateError,
      );

      final remainingOrders =
          await consoleRepo.watchActiveOrders(tenantId: 'saffron-spice').first;
      expect(remainingOrders.map((o) => o.id), ['ord-t8-r1']);

      final remainingReqs = await consoleRepo
          .watchActiveServiceRequests(tenantId: 'saffron-spice')
          .first;
      expect(remainingReqs.map((r) => r.id), ['req-waiter']);

      final completedWaiter = await consoleRepo.triageServiceRequest(
        requestId: 'req-waiter',
        nextStatus: ServiceRequestStatus.completed,
      );
      expect(completedWaiter.status, ServiceRequestStatus.completed);

      // Completed request cannot be transitioned back
      expect(
        () => consoleRepo.triageServiceRequest(
          requestId: 'req-waiter',
          nextStatus: ServiceRequestStatus.acknowledged,
        ),
        throwsStateError,
      );
    });
  });
}
