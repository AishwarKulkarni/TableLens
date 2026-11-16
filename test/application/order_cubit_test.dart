import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/order_cubit.dart';
import 'package:table_lens/data/datasources/datasources.dart';
import 'package:table_lens/data/repositories/mock_order_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/domain/entities/table_order.dart';

void main() {
  group('OrderCubit', () {
    late MockOrderRemoteDataSource remoteDataSource;
    late MockOrderRepository repository;
    late OrderCubit cubit;

    final testItem = CartItem(
      id: 'cart-1',
      item: const MenuItem(
        id: 'dish-1',
        name: 'Truffle Burger',
        description: 'Juicy truffle burger',
        price: 12.5,
        categoryId: 'c1',
        imageUrl: '',
        dietaryTags: [],
        rating: 4.8,
      ),
      quantity: 2,
    );

    setUp(() {
      remoteDataSource = MockOrderRemoteDataSource(
        latency: Duration.zero,
        preparationDelay: const Duration(milliseconds: 20),
        servedDelay: const Duration(milliseconds: 20),
      );
      repository = MockOrderRepository(remoteDataSource: remoteDataSource);
      cubit = OrderCubit(repository);
    });

    tearDown(() async {
      await cubit.close();
      remoteDataSource.dispose();
    });

    test('initial state has default empty values', () {
      expect(cubit.state.isSubmitting, false);
      expect(cubit.state.orderHistory, isEmpty);
      expect(cubit.state.latestOrder, isNull);
      expect(cubit.state.isSummaryOpen, false);
      expect(cubit.state.errorMessage, isNull);
    });

    test('submitOrder returns null if items are empty', () async {
      final order = await cubit.submitOrder(
        tableNumber: '4',
        items: const [],
        tenantId: 'kitchen-14',
      );

      expect(order, isNull);
      expect(cubit.state.orderHistory, isEmpty);
    });

    test('submitOrder dispatches normalized TableOrder with roundNumber and items', () async {
      cubit.bindSession(tableNumber: '4', tenantId: 'kitchen-14');

      final order = await cubit.submitOrder(
        tableNumber: '4',
        items: [testItem],
        tenantId: 'kitchen-14',
      );

      expect(order, isNotNull);
      expect(order!.roundNumber, 1);
      expect(order.tableNumber, '4');
      expect(order.items.length, 1);
      expect(order.items.first.item.name, 'Truffle Burger');
      expect(order.totalAmount, 25.0);
      expect(order.status, OrderStatus.dispatched);

      expect(cubit.state.orderHistory.length, 1);
      expect(cubit.state.latestOrder, order);
      expect(cubit.state.isSummaryOpen, true);
      expect(cubit.state.notificationMessage, contains('Table 4'));

      // Submit second round
      final secondOrder = await cubit.submitOrder(
        tableNumber: '4',
        items: [testItem],
        tenantId: 'kitchen-14',
      );

      expect(secondOrder, isNotNull);
      expect(secondOrder!.roundNumber, 2);
      expect(cubit.state.orderHistory.length, 2);
      expect(cubit.state.latestOrder, secondOrder);
    });

    test('reactively updates latestOrder and orderHistory on stream status transitions', () async {
      cubit.bindSession(tableNumber: '7', tenantId: 'sakura-bistro');

      final order = await cubit.submitOrder(
        tableNumber: '7',
        items: [testItem],
        tenantId: 'sakura-bistro',
      );

      expect(order, isNotNull);
      expect(cubit.state.latestOrder?.status, OrderStatus.dispatched);

      // Wait for preparation delay
      await Future.delayed(const Duration(milliseconds: 25));
      expect(cubit.state.latestOrder?.status, OrderStatus.inPreparation);
      expect(cubit.state.orderHistory.first.status, OrderStatus.inPreparation);

      // Wait for served delay
      await Future.delayed(const Duration(milliseconds: 25));
      expect(cubit.state.latestOrder?.status, OrderStatus.served);
      expect(cubit.state.orderHistory.first.status, OrderStatus.served);
    });

    test('rebinds session when table changes and cancels previous subscription', () async {
      cubit.bindSession(tableNumber: '1', tenantId: 'kitchen-14');

      await cubit.submitOrder(
        tableNumber: '1',
        items: [testItem],
        tenantId: 'kitchen-14',
      );
      expect(cubit.state.orderHistory.length, 1);

      // Rebind to Table 2 (which has no orders)
      cubit.bindSession(tableNumber: '2', tenantId: 'kitchen-14');
      await Future.delayed(Duration.zero);

      expect(cubit.state.orderHistory.length, 0);

      // Rebind back to Table 1
      cubit.bindSession(tableNumber: '1', tenantId: 'kitchen-14');
      await Future.delayed(Duration.zero);

      expect(cubit.state.orderHistory.length, 1);
    });

    test('callWaiter dispatches service request and sets notification', () async {
      await cubit.callWaiter('9', tenantId: 'kitchen-14');

      expect(cubit.state.lastServiceRequest, isNotNull);
      expect(cubit.state.lastServiceRequest!.tableNumber, '9');
      expect(cubit.state.lastServiceRequest!.type, ServiceRequestType.callWaiter);
      expect(cubit.state.notificationMessage, contains('Waiter notified'));
    });

    test('callWaiter passes reason and includes reason in notification', () async {
      await cubit.callWaiter('9', tenantId: 'kitchen-14', reason: 'Water Refill');

      expect(cubit.state.lastServiceRequest, isNotNull);
      expect(cubit.state.lastServiceRequest!.tableNumber, '9');
      expect(cubit.state.lastServiceRequest!.type, ServiceRequestType.callWaiter);
      expect(cubit.state.lastServiceRequest!.reason, 'Water Refill');
      expect(cubit.state.notificationMessage, contains('Water Refill'));
    });

    test('requestCheck dispatches service request and sets notification', () async {
      await cubit.requestCheck('9', tenantId: 'kitchen-14');

      expect(cubit.state.lastServiceRequest, isNotNull);
      expect(cubit.state.lastServiceRequest!.tableNumber, '9');
      expect(cubit.state.lastServiceRequest!.type, ServiceRequestType.requestCheck);
      expect(cubit.state.notificationMessage, contains('Bill request'));
    });

    test('modal controls and notification dismissal work properly', () {
      cubit.openSummaryModal();
      expect(cubit.state.isSummaryOpen, true);

      cubit.closeSummaryModal();
      expect(cubit.state.isSummaryOpen, false);

      cubit.dismissNotification();
      expect(cubit.state.notificationMessage, isNull);
    });
  });
}
