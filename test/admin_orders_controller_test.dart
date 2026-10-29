import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/core/domain/models/restaurant_table.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/features/admin/controllers/admin_orders_controller.dart';
import 'package:ar_menu/features/admin/services/csv_download_adapter.dart';

void main() {
  group('AdminOrdersController Tests', () {
    late FakeTableLensGateway gateway;
    late MemoryCsvDownloadAdapter downloadAdapter;
    late DateTime now;

    setUp(() {
      now = DateTime.now();
      downloadAdapter = MemoryCsvDownloadAdapter();

      // Seed 25 orders to test pagination across 2 pages (20 per page)
      final orders = <String, Order>{};
      for (int i = 1; i <= 25; i++) {
        final id = 'ord-$i';
        orders[id] = Order(
          id: id,
          venueId: 'v-test',
          tableNumber: (i % 3) + 1, // Tables 1, 2, 3
          tableId: 'tbl-${(i % 3) + 1}',
          status: i % 2 == 0 ? OrderStatus.done : OrderStatus.pending,
          submittedAt: now.subtract(Duration(minutes: i * 10)),
          items: [
            OrderItemSnapshot(
              id: 'li-$i',
              orderId: id,
              dishId: 'dish-1',
              dishNameSnapshot: 'Item $i',
              dishPriceSnapshot: 10000,
              quantity: 1,
            ),
          ],
        );
      }

      final tables = <String, RestaurantTable>{
        'tbl-1': RestaurantTable(id: 'tbl-1', venueId: 'v-test', tableNumber: 1, createdAt: now),
        'tbl-2': RestaurantTable(id: 'tbl-2', venueId: 'v-test', tableNumber: 2, createdAt: now),
        'tbl-3': RestaurantTable(id: 'tbl-3', venueId: 'v-test', tableNumber: 3, createdAt: now),
      };

      final orderRepo = FakeOrderRepository(initialOrders: orders);
      final tableRepo = FakeTableRepository(tables: tables, orderRepo: orderRepo);

      gateway = FakeTableLensGateway(
        orderRepo: orderRepo,
        tableRepo: tableRepo,
      );
    });

    test('initializes and loads first page with default all-time filters', () async {
      final controller = AdminOrdersController(
        gateway: gateway,
        venueId: 'v-test',
        downloadAdapter: downloadAdapter,
      );

      await controller.initialize();

      expect(controller.isLoading, isFalse);
      expect(controller.totalOrdersCount, equals(25));
      expect(controller.totalPages, equals(2));
      expect(controller.currentPage, equals(1));
      expect(controller.orders.length, equals(20));
      expect(controller.availableTables.length, equals(3));
      expect(controller.canGoNext, isTrue);
      expect(controller.canGoPrevious, isFalse);
    });

    test('navigates to next and previous page', () async {
      final controller = AdminOrdersController(
        gateway: gateway,
        venueId: 'v-test',
        downloadAdapter: downloadAdapter,
      );

      await controller.initialize();
      expect(controller.currentPage, equals(1));

      await controller.nextPage();
      expect(controller.currentPage, equals(2));
      expect(controller.orders.length, equals(5)); // Remaining 5 of 25
      expect(controller.canGoNext, isFalse);
      expect(controller.canGoPrevious, isTrue);

      await controller.previousPage();
      expect(controller.currentPage, equals(1));
      expect(controller.orders.length, equals(20));
      expect(controller.canGoNext, isTrue);
      expect(controller.canGoPrevious, isFalse);
    });

    test('filters orders by table', () async {
      final controller = AdminOrdersController(
        gateway: gateway,
        venueId: 'v-test',
        downloadAdapter: downloadAdapter,
      );

      await controller.initialize();

      // Filter by Table 1
      await controller.setTableFilter('tbl-1');
      expect(controller.selectedTableId, equals('tbl-1'));
      expect(controller.orders.every((o) => o.tableNumber == 1), isTrue);
      expect(controller.currentPage, equals(1));

      // Reset to All Tables
      await controller.setTableFilter(null);
      expect(controller.selectedTableId, isNull);
      expect(controller.totalOrdersCount, equals(25));
    });

    test('filters orders by status', () async {
      final controller = AdminOrdersController(
        gateway: gateway,
        venueId: 'v-test',
        downloadAdapter: downloadAdapter,
      );

      await controller.initialize();

      // Filter by Pending
      await controller.setStatusFilter(OrderStatus.pending);
      expect(controller.selectedStatus, equals(OrderStatus.pending));
      expect(controller.orders.every((o) => o.status == OrderStatus.pending), isTrue);

      // Filter by Done
      await controller.setStatusFilter(OrderStatus.done);
      expect(controller.selectedStatus, equals(OrderStatus.done));
      expect(controller.orders.every((o) => o.status == OrderStatus.done), isTrue);

      // Filter by All
      await controller.setStatusFilter(null);
      expect(controller.selectedStatus, isNull);
      expect(controller.totalOrdersCount, equals(25));
    });

    test('filters orders by date presets', () async {
      final controller = AdminOrdersController(
        gateway: gateway,
        venueId: 'v-test',
        downloadAdapter: downloadAdapter,
      );

      await controller.initialize();

      // Today (since orders were created minutes ago, they all match today)
      await controller.setDatePreset(DateFilterPreset.today);
      expect(controller.datePreset, equals(DateFilterPreset.today));
      expect(controller.orders.isNotEmpty, isTrue);

      // Yesterday (should return 0 orders since all seeded orders are within the hour)
      await controller.setDatePreset(DateFilterPreset.yesterday);
      expect(controller.datePreset, equals(DateFilterPreset.yesterday));
      expect(controller.orders.isEmpty, isTrue);
      expect(controller.totalOrdersCount, equals(0));
      expect(controller.totalPages, equals(1));
    });

    test('exportCsv exports all filtered orders and invokes download adapter', () async {
      final controller = AdminOrdersController(
        gateway: gateway,
        venueId: 'v-test',
        downloadAdapter: downloadAdapter,
      );

      await controller.initialize();

      // Export all 25 orders
      await controller.exportCsv(filename: 'test_export.csv');

      expect(downloadAdapter.downloadHistory.length, equals(1));
      expect(downloadAdapter.lastDownloadedFilename, equals('test_export.csv'));
      final csv = downloadAdapter.lastDownloadedContent!;
      final lines = csv.split('\n').where((l) => l.trim().isNotEmpty).toList();
      // 1 header + 25 rows = 26 lines
      expect(lines.length, equals(26));

      // Now filter by status 'done' (12 orders) and export
      await controller.setStatusFilter(OrderStatus.done);
      await controller.exportCsv(filename: 'done_orders.csv');

      expect(downloadAdapter.downloadHistory.length, equals(2));
      expect(downloadAdapter.lastDownloadedFilename, equals('done_orders.csv'));
      final doneCsv = downloadAdapter.lastDownloadedContent!;
      final doneLines = doneCsv.split('\n').where((l) => l.trim().isNotEmpty).toList();
      expect(doneLines.length, equals(13)); // 1 header + 12 rows
    });
  });
}
