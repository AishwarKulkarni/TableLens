import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/order_cubit.dart';
import 'package:table_lens/data/repositories/supabase_order_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/dish_modifier.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/domain/entities/table_order.dart';

import '../helpers/fake_data_sources.dart';

void main() {
  group('OrderCubit', () {
    late FakeOrderRemoteDataSource remoteDataSource;
    late SupabaseOrderRepository repository;
    late OrderCubit cubit;

    final testItem = CartItem(
      id: 'cart-1',
      item: const MenuItem(
        id: 'dish-butter-chicken',
        name: 'Old Delhi Butter Chicken',
        description: 'Tandoori chicken in tomato makhani gravy',
        price: 495,
        categoryId: 'c-special',
        imageUrl: '',
        dietaryTags: [DietaryTag.nonVeg],
        rating: 4.9,
      ),
      quantity: 2,
    );

    setUp(() {
      remoteDataSource = FakeOrderRemoteDataSource(
        preparationDelay: const Duration(milliseconds: 20),
        servedDelay: const Duration(milliseconds: 20),
      );
      repository = SupabaseOrderRepository(remoteDataSource: remoteDataSource);
      cubit = OrderCubit(repository);
    });

    tearDown(() async {
      await cubit.close();
      remoteDataSource.dispose();
    });

    test('initial state has default empty values', () {
      expect(cubit.state.isSubmitting, false);
      expect(cubit.state.isSendingServiceRequest, false);
      expect(cubit.state.orderHistory, isEmpty);
      expect(cubit.state.activeServiceRequests, isEmpty);
      expect(cubit.state.latestOrder, isNull);
      expect(cubit.state.isSummaryOpen, false);
      expect(cubit.state.errorMessage, isNull);
    });

    test('submitOrder returns null if items are empty', () async {
      final order = await cubit.submitOrder(
        tableNumber: '4',
        items: const [],
        tenantId: 'saffron-spice',
      );

      expect(order, isNull);
      expect(cubit.state.orderHistory, isEmpty);
    });

    test('submitOrder dispatches normalized TableOrder with roundNumber and items', () async {
      cubit.bindSession(tableNumber: '4', tenantId: 'saffron-spice');

      final order = await cubit.submitOrder(
        tableNumber: '4',
        items: [testItem],
        tenantId: 'saffron-spice',
      );

      expect(order, isNotNull);
      expect(order!.roundNumber, 1);
      expect(order.tableNumber, '4');
      expect(order.items.length, 1);
      expect(order.items.first.item.name, 'Old Delhi Butter Chicken');
      expect(order.totalAmount, 990);
      expect(order.status, OrderStatus.dispatched);

      expect(cubit.state.orderHistory.length, 1);
      expect(cubit.state.latestOrder, order);
      expect(cubit.state.isSummaryOpen, true);
      expect(cubit.state.notificationMessage, contains('Table 4'));

      final secondOrder = await cubit.submitOrder(
        tableNumber: '4',
        items: [testItem],
        tenantId: 'saffron-spice',
      );

      expect(secondOrder, isNotNull);
      expect(secondOrder!.roundNumber, 2);
      expect(cubit.state.orderHistory.length, 2);
      expect(cubit.state.latestOrder, secondOrder);
    });

    test('reactively updates latestOrder and orderHistory on realtime stream transitions', () async {
      cubit.bindSession(tableNumber: '7', tenantId: 'saffron-spice');

      final order = await cubit.submitOrder(
        tableNumber: '7',
        items: [testItem],
        tenantId: 'saffron-spice',
      );

      expect(order, isNotNull);
      expect(cubit.state.latestOrder?.status, OrderStatus.dispatched);

      await Future.delayed(const Duration(milliseconds: 25));
      expect(cubit.state.latestOrder?.status, OrderStatus.inPreparation);
      expect(cubit.state.orderHistory.first.status, OrderStatus.inPreparation);

      await Future.delayed(const Duration(milliseconds: 25));
      expect(cubit.state.latestOrder?.status, OrderStatus.served);
      expect(cubit.state.orderHistory.first.status, OrderStatus.served);

      // Settling order to 'paid' removes it from active table orders
      remoteDataSource.simulateOrderStatusChange(
        tenantId: 'saffron-spice',
        tableNumber: '7',
        orderId: order!.id,
        newStatus: 'paid',
      );
      await Future.delayed(Duration.zero);
      expect(cubit.state.orderHistory, isEmpty);
      expect(cubit.state.latestOrder, isNull);
    });

    test('rebinds session when table changes and cancels previous subscription', () async {
      cubit.bindSession(tableNumber: '1', tenantId: 'saffron-spice');

      await cubit.submitOrder(
        tableNumber: '1',
        items: [testItem],
        tenantId: 'saffron-spice',
      );
      expect(cubit.state.orderHistory.length, 1);

      cubit.bindSession(tableNumber: '2', tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);
      expect(cubit.state.orderHistory.length, 0);

      cubit.bindSession(tableNumber: '1', tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);
      expect(cubit.state.orderHistory.length, 1);
    });

    test('callWaiter, requestCheck, realtime acknowledgement, and cancellation work cleanly', () async {
      cubit.bindSession(tableNumber: '9', tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);

      final waiterReq = await cubit.callWaiter(
        '9',
        tenantId: 'saffron-spice',
        reason: 'Water Refill',
      );
      expect(waiterReq, isNotNull);
      expect(cubit.state.lastServiceRequest!.type, ServiceRequestType.callWaiter);
      expect(cubit.state.lastServiceRequest!.reason, 'Water Refill');
      expect(cubit.state.activeServiceRequests.length, 1);
      expect(cubit.state.notificationMessage, contains('Water Refill'));

      // Staff acknowledges via realtime
      remoteDataSource.simulateServiceRequestStatusChange(
        tenantId: 'saffron-spice',
        tableNumber: '9',
        requestId: waiterReq!.id,
        newStatus: 'acknowledged',
      );
      await Future.delayed(Duration.zero);
      expect(
        cubit.state.activeServiceRequests.first.status,
        ServiceRequestStatus.acknowledged,
      );
      expect(cubit.state.notificationMessage, contains('acknowledged'));

      // Guest requests check
      final billReq = await cubit.requestCheck('9', tenantId: 'saffron-spice');
      expect(billReq, isNotNull);
      expect(cubit.state.lastServiceRequest!.type, ServiceRequestType.requestCheck);
      expect(cubit.state.notificationMessage, contains('Bill request'));

      // Guest cancels bill request
      final cancelled = await cubit.cancelServiceRequest(billReq!.id);
      expect(cancelled, isTrue);
      expect(
        cubit.state.activeServiceRequests.any((r) => r.id == billReq.id),
        isFalse,
      );
    });

    test('callWaiter and requestCheck emit errorMessage when remote call fails', () async {
      remoteDataSource.shouldThrowOnServiceRequest = true;

      final res = await cubit.callWaiter('9', tenantId: 'saffron-spice');
      expect(res, isNull);
      expect(cubit.state.errorMessage, contains('Failed to notify waitstaff'));

      final billRes = await cubit.requestCheck('9', tenantId: 'saffron-spice');
      expect(billRes, isNull);
      expect(cubit.state.errorMessage, contains('Failed to request bill'));
    });

    test('modal controls, error dismissal, and notification dismissal work properly', () {
      cubit.openSummaryModal();
      expect(cubit.state.isSummaryOpen, true);

      cubit.closeSummaryModal();
      expect(cubit.state.isSummaryOpen, false);

      cubit.dismissNotification();
      expect(cubit.state.notificationMessage, isNull);

      cubit.dismissError();
      expect(cubit.state.errorMessage, isNull);
    });

    test('submitOrder strips noisy prefixes on server rejection and preserves orderHistory', () async {
      final menuSource = FakeMenuRemoteDataSource(
        unavailableItemIds: {'dish-butter-chicken'},
      );
      final guardedSource = FakeOrderRemoteDataSource(menuDataSource: menuSource);
      addTearDown(guardedSource.dispose);
      final guardedCubit = OrderCubit(
        SupabaseOrderRepository(remoteDataSource: guardedSource),
      );
      addTearDown(guardedCubit.close);

      final result = await guardedCubit.submitOrder(
        tableNumber: '5',
        items: [testItem],
        tenantId: 'saffron-spice',
      );

      expect(result, isNull);
      expect(guardedCubit.state.isSubmitting, false);
      expect(guardedCubit.state.isSummaryOpen, false);
      expect(guardedCubit.state.orderHistory, isEmpty);
      expect(
        guardedCubit.state.errorMessage,
        'Dish "Old Delhi Butter Chicken" is currently unavailable.',
      );
    });

    test('submitOrder computes authoritative server pricing with selected modifiers', () async {
      final menuSource = FakeMenuRemoteDataSource();
      final pricedSource = FakeOrderRemoteDataSource(menuDataSource: menuSource);
      addTearDown(pricedSource.dispose);
      final pricedCubit = OrderCubit(
        SupabaseOrderRepository(remoteDataSource: pricedSource),
      );
      addTearDown(pricedCubit.close);

      final tamperedItem = CartItem(
        id: 'ci-mod',
        item: const MenuItem(
          id: 'dish-butter-chicken',
          name: 'Tampered Name',
          description: '',
          price: 1,
          categoryId: 'c-special',
          imageUrl: '',
        ),
        quantity: 2,
        selectedModifiers: const [
          SelectedModifier(
            groupId: 'mg-bc-spice',
            groupName: 'Spice Level',
            optionId: 'mo-bc-classic',
            optionName: 'Classic',
            priceDelta: 0,
          ),
          SelectedModifier(
            groupId: 'mg-bc-portion',
            groupName: 'Portion Size',
            optionId: 'mo-bc-family',
            optionName: 'Family Bowl',
            priceDelta: 180,
          ),
          SelectedModifier(
            groupId: 'mg-bc-addons',
            groupName: 'Add-Ons',
            optionId: 'mo-bc-gravy',
            optionName: 'Extra Makhani Gravy',
            priceDelta: 60,
          ),
        ],
      );

      final order = await pricedCubit.submitOrder(
        tableNumber: '3',
        items: [tamperedItem],
        tenantId: 'saffron-spice',
      );

      expect(order, isNotNull);
      expect(order!.totalAmount, 1470);
      expect(order.items.first.unitPrice, 735);
      expect(order.items.first.selectedModifiers.length, 3);
    });
  });
}
