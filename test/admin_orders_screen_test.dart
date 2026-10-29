import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/core/domain/models/restaurant_table.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/screens/admin/admin_orders_screen.dart';
import 'package:ar_menu/core/presentation/screens/admin/admin_shell_scaffold.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import 'package:ar_menu/features/admin/services/csv_download_adapter.dart';

void main() {
  group('AdminOrdersScreen Widget & UI Integration Tests', () {
    late FakeTableLensGateway gateway;
    late MemoryCsvDownloadAdapter downloadAdapter;
    late DateTime testDate;

    setUp(() {
      testDate = DateTime.now();

      final order1 = Order(
        id: 'ord-a9f2',
        venueId: 'v-demo-kitchen',
        tableNumber: 4,
        tableId: 'tbl-4',
        status: OrderStatus.done,
        submittedAt: testDate,
        items: const [
          OrderItemSnapshot(
            id: 'li-1',
            orderId: 'ord-a9f2',
            dishId: 'dish-1',
            dishNameSnapshot: 'Margherita Pizza',
            dishPriceSnapshot: 35000,
            quantity: 2,
            specialRequest: 'Extra crispy crust',
          ),
          OrderItemSnapshot(
            id: 'li-2',
            orderId: 'ord-a9f2',
            dishId: 'dish-2',
            dishNameSnapshot: 'Tiramisu',
            dishPriceSnapshot: 15000,
            quantity: 1,
          ),
        ],
      );

      final order2 = Order(
        id: 'ord-8d1b',
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        tableId: 'tbl-1',
        status: OrderStatus.pending,
        submittedAt: testDate.subtract(const Duration(minutes: 15)),
        items: const [
          OrderItemSnapshot(
            id: 'li-3',
            orderId: 'ord-8d1b',
            dishId: 'dish-3',
            dishNameSnapshot: 'Cold Brew',
            dishPriceSnapshot: 32000,
            quantity: 1,
          ),
        ],
      );

      final orders = {'ord-a9f2': order1, 'ord-8d1b': order2};
      final tables = {
        'tbl-1': RestaurantTable(id: 'tbl-1', venueId: 'v-demo-kitchen', tableNumber: 1, createdAt: testDate),
        'tbl-4': RestaurantTable(id: 'tbl-4', venueId: 'v-demo-kitchen', tableNumber: 4, createdAt: testDate),
      };

      downloadAdapter = MemoryCsvDownloadAdapter();
      final orderRepo = FakeOrderRepository(initialOrders: orders);
      final tableRepo = FakeTableRepository(tables: tables, orderRepo: orderRepo);

      gateway = FakeTableLensGateway(
        orderRepo: orderRepo,
        tableRepo: tableRepo,
      );
    });

    Widget buildTestScreen() {
      return MaterialApp(
        home: TableLensGatewayScope(
          gateway: gateway,
          child: AdminShellScaffold(
            authService: gateway.authService,
            child: AdminOrdersScreen(
              gateway: gateway,
              venueId: 'v-demo-kitchen',
              downloadAdapter: downloadAdapter,
            ),
          ),
        ),
      );
    }

    testWidgets('renders Admin Orders screen inside AdminShellScaffold with table columns', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Navigation & Shell
      expect(find.text('TableLens Admin'), findsOneWidget);
      expect(find.text('Order History & Audit'), findsOneWidget);

      // Filter Bar elements
      expect(find.byKey(const Key('date_preset_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('table_filter_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('status_filter_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('export_csv_btn')), findsOneWidget);

      // Table Header
      expect(find.text('Order ID'), findsOneWidget);
      expect(find.text('Table'), findsOneWidget);
      expect(find.text('Submitted'), findsOneWidget);
      expect(find.text('Line Items Summary'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);

      // Order 1 row data
      expect(find.text('#A9F2'), findsOneWidget);
      expect(find.text('T-4'), findsOneWidget);
      expect(find.text('3 items'), findsOneWidget);
      expect(find.text('₹ 850.00'), findsOneWidget);
      expect(find.text('DONE'), findsOneWidget);

      // Order 2 row data
      expect(find.text('#8D1B'), findsOneWidget);
      expect(find.text('T-1'), findsOneWidget);
      expect(find.text('1 item'), findsOneWidget);
      expect(find.text('₹ 320.00'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);

      // Pagination indicator
      expect(find.text('Page 1 of 1'), findsOneWidget);
    });

    testWidgets('expands row to reveal frozen snapshots, quantities, and special requests', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Snapshot line items shouldn't be visible before expansion
      expect(find.text('2x Margherita Pizza'), findsNothing);
      expect(find.text('Extra crispy crust'), findsNothing);

      // Tap expand chevron on order 1
      final expandBtn = find.byKey(const Key('expand_btn_ord-a9f2'));
      expect(expandBtn, findsOneWidget);
      await tester.tap(expandBtn);
      await tester.pumpAndSettle();

      // Verify frozen snapshots and special notes are rendered
      expect(find.text('2x Margherita Pizza'), findsOneWidget);
      expect(find.textContaining('₹ 350.00 ea'), findsOneWidget);
      expect(find.textContaining('₹ 700.00'), findsOneWidget);
      expect(find.textContaining('Extra crispy crust'), findsOneWidget);

      expect(find.text('1x Tiramisu'), findsOneWidget);
      expect(find.textContaining('₹ 150.00 ea'), findsOneWidget);

      // Tap again to collapse
      await tester.tap(expandBtn);
      await tester.pumpAndSettle();
      expect(find.text('2x Margherita Pizza'), findsNothing);
    });

    testWidgets('filters orders by status dropdown', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      expect(find.text('#A9F2'), findsOneWidget);
      expect(find.text('#8D1B'), findsOneWidget);

      // Select 'Pending' in Status dropdown
      await tester.tap(find.byKey(const Key('status_filter_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pending').last);
      await tester.pumpAndSettle();

      expect(find.text('#8D1B'), findsOneWidget);
      expect(find.text('#A9F2'), findsNothing);

      // Select 'Done'
      await tester.tap(find.byKey(const Key('status_filter_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Done').last);
      await tester.pumpAndSettle();

      expect(find.text('#A9F2'), findsOneWidget);
      expect(find.text('#8D1B'), findsNothing);
    });

    testWidgets('filters orders by table dropdown', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Select 'Table 4' in Table dropdown
      await tester.tap(find.byKey(const Key('table_filter_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Table 4').last);
      await tester.pumpAndSettle();

      expect(find.text('#A9F2'), findsOneWidget);
      expect(find.text('#8D1B'), findsNothing);
    });

    testWidgets('shows empty state when no orders match filter', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Set date preset to Yesterday (no orders exist yesterday)
      await tester.tap(find.byKey(const Key('date_preset_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Yesterday').last);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('orders_empty_state')), findsOneWidget);
      expect(find.text('No orders found matching the selected filters.'), findsOneWidget);
    });

    testWidgets('tapping Export CSV triggers download adapter and shows confirmation SnackBar', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      expect(downloadAdapter.downloadHistory.isEmpty, isTrue);

      await tester.tap(find.byKey(const Key('export_csv_btn')));
      await tester.pumpAndSettle();

      expect(downloadAdapter.downloadHistory.length, equals(1));
      expect(downloadAdapter.lastDownloadedContent, contains('Margherita Pizza'));
      expect(find.text('CSV export downloaded successfully'), findsOneWidget);
    });

    testWidgets('supports pagination navigation across multiple pages (20 per page)', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Seed 25 orders
      final multiOrders = <String, Order>{};
      for (int i = 1; i <= 25; i++) {
        final id = 'ord-page-$i';
        multiOrders[id] = Order(
          id: id,
          venueId: 'v-demo-kitchen',
          tableNumber: 1,
          tableId: 'tbl-1',
          status: OrderStatus.done,
          submittedAt: testDate.subtract(Duration(minutes: i)),
          items: const [
            OrderItemSnapshot(
              id: 'li-item',
              orderId: 'ord',
              dishId: 'dish-1',
              dishNameSnapshot: 'Pizza',
              dishPriceSnapshot: 20000,
              quantity: 1,
            ),
          ],
        );
      }

      final pagedRepo = FakeOrderRepository(initialOrders: multiOrders);
      final pagedGateway = FakeTableLensGateway(orderRepo: pagedRepo);

      await tester.pumpWidget(
        MaterialApp(
          home: TableLensGatewayScope(
            gateway: pagedGateway,
            child: AdminOrdersScreen(
              gateway: pagedGateway,
              venueId: 'v-demo-kitchen',
              downloadAdapter: downloadAdapter,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page 1 of 2'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('pagination_next_btn')));
      await tester.pumpAndSettle();

      final prevBtn = tester.widget<OutlinedButton>(find.byKey(const Key('pagination_prev_btn')));
      final nextBtn = tester.widget<OutlinedButton>(find.byKey(const Key('pagination_next_btn')));
      expect(prevBtn.onPressed, isNull); // Disabled on page 1
      expect(nextBtn.onPressed, isNotNull); // Enabled

      // Click Next
      await tester.tap(find.byKey(const Key('pagination_next_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Page 2 of 2'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('pagination_prev_btn')));
      await tester.pumpAndSettle();

      final prevBtn2 = tester.widget<OutlinedButton>(find.byKey(const Key('pagination_prev_btn')));
      final nextBtn2 = tester.widget<OutlinedButton>(find.byKey(const Key('pagination_next_btn')));
      expect(prevBtn2.onPressed, isNotNull);
      expect(nextBtn2.onPressed, isNull); // Disabled on last page
    });
  });
}
