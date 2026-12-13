import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/staff_console_cubit.dart';
import 'package:table_lens/data/dtos/order_dto.dart';
import 'package:table_lens/data/dtos/service_request_dto.dart';
import 'package:table_lens/data/repositories/supabase_staff_console_repository.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/domain/entities/table_order.dart';

import '../helpers/fake_data_sources.dart';

void main() {
  group('StaffConsoleCubit', () {
    late FakeOrderRemoteDataSource orderDataSource;
    late FakeStaffRemoteDataSource staffDataSource;
    late SupabaseStaffConsoleRepository repository;
    late StaffConsoleCubit cubit;

    OrderDto buildOrder({
      required String id,
      required String tableNumber,
      required int roundNumber,
      required DateTime createdAt,
      String status = 'dispatched',
      double total = 495,
    }) {
      return OrderDto(
        id: id,
        tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
        tableNumber: tableNumber,
        status: status,
        totalAmount: total,
        roundNumber: roundNumber,
        createdAt: createdAt,
        items: [
          OrderItemDto(
            id: 'oi-$id',
            orderId: id,
            menuItemId: 'dish-butter-chicken',
            itemName: 'Old Delhi Butter Chicken',
            unitPrice: total,
            quantity: 1,
          ),
        ],
      );
    }

    setUp(() {
      orderDataSource = FakeOrderRemoteDataSource();
      staffDataSource = FakeStaffRemoteDataSource(
        orderDataSource: orderDataSource,
      );
      repository = SupabaseStaffConsoleRepository(
        remoteDataSource: staffDataSource,
      );
      cubit = StaffConsoleCubit(repository);
    });

    tearDown(() async {
      await cubit.close();
      staffDataSource.dispose();
      orderDataSource.dispose();
    });

    test('startWatching groups orders by table in FIFO order and sorts rounds ascending', () async {
      final t0 = DateTime(2026, 12, 9, 12, 0, 0);
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-t5-r2',
          tableNumber: '5',
          roundNumber: 2,
          createdAt: t0.add(const Duration(minutes: 10)),
        ),
      );
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-t2-r1',
          tableNumber: '2',
          roundNumber: 1,
          createdAt: t0.add(const Duration(minutes: 5)),
        ),
      );
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-t5-r1',
          tableNumber: '5',
          roundNumber: 1,
          createdAt: t0,
        ),
      );

      cubit.startWatching(tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);

      expect(cubit.state.isLoading, false);
      final grouped = cubit.state.ordersGroupedByTable;
      expect(grouped.keys.toList(), ['5', '2']);
      expect(grouped['5']!.map((o) => o.roundNumber).toList(), [1, 2]);
      expect(grouped['2']!.map((o) => o.roundNumber).toList(), [1]);
    });

    test('advanceOrderStatus progresses dispatched -> inPreparation -> served -> paid', () async {
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-1',
          tableNumber: '4',
          roundNumber: 1,
          createdAt: DateTime(2026, 12, 9, 12, 0),
        ),
      );
      cubit.startWatching(tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);

      expect(cubit.state.activeOrders.single.status, OrderStatus.dispatched);

      expect(await cubit.advanceOrderStatus(cubit.state.activeOrders.single), true);
      await Future.delayed(Duration.zero);
      expect(cubit.state.activeOrders.single.status, OrderStatus.inPreparation);

      expect(await cubit.advanceOrderStatus(cubit.state.activeOrders.single), true);
      await Future.delayed(Duration.zero);
      expect(cubit.state.activeOrders.single.status, OrderStatus.served);

      expect(await cubit.advanceOrderStatus(cubit.state.activeOrders.single), true);
      await Future.delayed(Duration.zero);
      expect(cubit.state.activeOrders, isEmpty);
      expect(cubit.state.busyOrderIds, isEmpty);
    });

    test('advanceOrderStatus surfaces error and keeps queue when mutation fails', () async {
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-1',
          tableNumber: '4',
          roundNumber: 1,
          createdAt: DateTime(2026, 12, 9, 12, 0),
        ),
      );
      cubit.startWatching(tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);

      staffDataSource.shouldThrowOnMutation = true;
      final ok = await cubit.advanceOrderStatus(cubit.state.activeOrders.single);

      expect(ok, false);
      expect(cubit.state.errorMessage, 'Failed to advance order status.');
      expect(cubit.state.activeOrders.single.status, OrderStatus.dispatched);
      expect(cubit.state.busyOrderIds, isEmpty);
    });

    test('acknowledgeRequest, completeRequest, and pendingServiceRequestCount update live', () async {
      final now = DateTime(2026, 12, 9, 12, 0);
      staffDataSource.seedServiceRequest(
        ServiceRequestDto(
          id: 'req-1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '3',
          type: 'callWaiter',
          reason: 'Water Refill',
          status: 'pending',
          createdAt: now,
        ),
      );
      staffDataSource.seedServiceRequest(
        ServiceRequestDto(
          id: 'req-2',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '7',
          type: 'requestCheck',
          status: 'pending',
          createdAt: now.add(const Duration(minutes: 1)),
        ),
      );

      cubit.startWatching(tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);

      expect(cubit.state.pendingServiceRequestCount, 2);

      expect(await cubit.acknowledgeRequest('req-1'), true);
      await Future.delayed(Duration.zero);
      expect(cubit.state.pendingServiceRequestCount, 1);
      expect(
        cubit.state.activeServiceRequests
            .firstWhere((r) => r.id == 'req-1')
            .status,
        ServiceRequestStatus.acknowledged,
      );

      expect(await cubit.completeRequest('req-1'), true);
      await Future.delayed(Duration.zero);
      expect(
        cubit.state.activeServiceRequests.any((r) => r.id == 'req-1'),
        false,
      );
    });

    test('settleTable settles all active table rounds and completes bill request atomically', () async {
      final now = DateTime(2026, 12, 9, 12, 0);
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-7-1',
          tableNumber: '7',
          roundNumber: 1,
          createdAt: now,
          status: 'served',
        ),
      );
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-7-2',
          tableNumber: '7',
          roundNumber: 2,
          createdAt: now.add(const Duration(minutes: 5)),
          status: 'inPreparation',
        ),
      );
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-9-1',
          tableNumber: '9',
          roundNumber: 1,
          createdAt: now,
        ),
      );
      staffDataSource.seedServiceRequest(
        ServiceRequestDto(
          id: 'bill-7',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '7',
          type: 'requestCheck',
          status: 'pending',
          createdAt: now.add(const Duration(minutes: 6)),
        ),
      );

      cubit.startWatching(tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);

      final settled = await cubit.settleTable(
        tableNumber: '7',
        billRequestId: 'bill-7',
      );
      await Future.delayed(Duration.zero);

      expect(settled, 2);
      expect(cubit.state.activeOrders.map((o) => o.tableNumber).toList(), ['9']);
      expect(cubit.state.activeServiceRequests, isEmpty);
      expect(cubit.state.notificationMessage, 'Settled 2 orders for Table 7.');
      expect(cubit.state.busySettlementTables, isEmpty);

      cubit.dismissNotification();
      expect(cubit.state.notificationMessage, isNull);
    });

    test('settleTable preserves orders and emits error when settlement fails', () async {
      staffDataSource.seedOrder(
        buildOrder(
          id: 'ord-7-1',
          tableNumber: '7',
          roundNumber: 1,
          createdAt: DateTime(2026, 12, 9, 12, 0),
        ),
      );
      cubit.startWatching(tenantId: 'saffron-spice');
      await Future.delayed(Duration.zero);

      staffDataSource.shouldThrowOnMutation = true;
      final settled = await cubit.settleTable(tableNumber: '7');

      expect(settled, isNull);
      expect(cubit.state.activeOrders.length, 1);
      expect(cubit.state.errorMessage, 'Failed to settle table session.');
      expect(cubit.state.busySettlementTables, isEmpty);

      cubit.dismissError();
      expect(cubit.state.errorMessage, isNull);
    });
  });
}
