import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/gateway/tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import 'package:ar_menu/features/kitchen/controllers/kitchen_dashboard_controller.dart';
import 'package:ar_menu/features/kitchen/presentation/screens/kitchen_dashboard_screen.dart';
import 'package:ar_menu/features/kitchen/presentation/widgets/order_card.dart';
import 'package:ar_menu/features/kitchen/presentation/widgets/history_drawer.dart';
import 'package:ar_menu/features/kitchen/presentation/widgets/floating_undo_banner.dart';
import 'package:ar_menu/features/kitchen/services/kitchen_audio_adapter.dart';
import 'package:ar_menu/features/kitchen/services/screen_wake_lock_adapter.dart';
import 'package:ar_menu/features/kitchen/services/fullscreen_adapter.dart';

void main() {
  group('T020: Kitchen Order Operations — Strikethrough, Bumps, 5s Undo & History Recall', () {
    late MemoryKitchenAudioAdapter audioAdapter;
    late MemoryScreenWakeLockAdapter wakeLockAdapter;
    late MemoryFullscreenAdapter fullscreenAdapter;
    const venueId = 'v-demo-kitchen';

    setUp(() {
      audioAdapter = MemoryKitchenAudioAdapter();
      wakeLockAdapter = MemoryScreenWakeLockAdapter();
      fullscreenAdapter = MemoryFullscreenAdapter();
    });

    Widget createTestWidget({
      required KitchenDashboardController controller,
      required TableLensGateway gateway,
      Size size = const Size(1280, 800),
    }) {
      return MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: TableLensGatewayScope(
            gateway: gateway,
            child: Scaffold(
              body: KitchenDashboardScreen(
                gateway: gateway,
                controller: controller,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('1. Plating Strikethrough: toggles visual strikethrough styling in local memory without mutating DB',
        (tester) async {
      final now = DateTime.now();
      final order = Order(
        id: 'ord-strike-1',
        venueId: venueId,
        tableNumber: 5,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 5)),
        items: const [
          OrderItemSnapshot(
            id: 'li-dish-1',
            orderId: 'ord-strike-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Crispy Truffle Fries',
            dishPriceSnapshot: 25000,
            quantity: 2,
          ),
        ],
      );

      final repo = FakeOrderRepository(initialOrders: {'ord-strike-1': order});
      final customGateway = FakeTableLensGateway(orderRepo: repo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller, gateway: customGateway));
      await tester.pump();

      // Initially not plated
      expect(controller.isItemPlated('li-dish-1'), isFalse);
      expect(find.byIcon(Icons.check_circle), findsNothing);

      // Tap on dish row to strike through
      await tester.tap(find.text('Crispy Truffle Fries'));
      await tester.pump();

      expect(controller.isItemPlated('li-dish-1'), isTrue);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      final textWidget = tester.widget<Text>(find.text('Crispy Truffle Fries'));
      expect(textWidget.style?.decoration, TextDecoration.lineThrough);

      // Verify DB was NOT mutated (remains pure local in-memory checklist state)
      final dbOrder = await customGateway.orderRepository.getOrderByToken('ord-strike-1');
      expect(dbOrder?.status, OrderStatus.pending);

      // Tap again to un-strike
      await tester.tap(find.text('Crispy Truffle Fries'));
      await tester.pump();

      expect(controller.isItemPlated('li-dish-1'), isFalse);
      expect(find.byIcon(Icons.check_circle), findsNothing);

      final unplatedTextWidget = tester.widget<Text>(find.text('Crispy Truffle Fries'));
      expect(unplatedTextWidget.style?.decoration, isNull);

      controller.dispose();
    });

    testWidgets('2. Large Bump Button (>=56px) with 200ms exit animation & DB persistence',
        (tester) async {
      final now = DateTime.now();
      final order = Order(
        id: 'ord-bump-200',
        venueId: venueId,
        tableNumber: 8,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 8)),
        items: const [
          OrderItemSnapshot(
            id: 'li-200',
            orderId: 'ord-bump-200',
            dishId: 'dish-1',
            dishNameSnapshot: 'Classic Smash Burger',
            dishPriceSnapshot: 42000,
            quantity: 1,
          ),
        ],
      );

      final repo = FakeOrderRepository(initialOrders: {'ord-bump-200': order});
      final customGateway = FakeTableLensGateway(orderRepo: repo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller, gateway: customGateway));
      await tester.pump();

      // Check button touch target height >= 56px
      final bumpButtonFinder = find.widgetWithText(ElevatedButton, 'MARK DONE  ✓');
      expect(bumpButtonFinder, findsOneWidget);
      final buttonSize = tester.getSize(bumpButtonFinder);
      expect(buttonSize.height, greaterThanOrEqualTo(56.0));

      // Tap MARK DONE
      await tester.tap(bumpButtonFinder);
      await tester.pump(); // t = 0ms: animation started, card still present
      expect(find.text('TABLE 8'), findsOneWidget);

      // Advance by 100ms (halfway through 200ms easeOut animation)
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('TABLE 8'), findsOneWidget); // Still visible during animation

      // Advance past 200ms animation
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(); // rebuild after status listener triggers onMarkDone

      // Order card removed from live queue
      expect(find.byType(OrderCard), findsNothing);
      expect(find.text('ALL ORDERS SERVED!'), findsOneWidget);

      // Verify DB record was updated: status = done, completedAt != null
      final persisted = await customGateway.orderRepository.getOrderByToken('ord-bump-200');
      expect(persisted?.status, OrderStatus.done);
      expect(persisted?.completedAt, isNotNull);

      controller.dispose();
    });

    testWidgets('3. 5-Second Floating Undo Snackbar: undo restores card back to exact FIFO position',
        (tester) async {
      final now = DateTime.now();
      final orderOld = Order(
        id: 'ord-fifo-1',
        venueId: venueId,
        tableNumber: 4,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 20)),
        items: const [
          OrderItemSnapshot(
            id: 'li-1',
            orderId: 'ord-fifo-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Pizza',
            dishPriceSnapshot: 1000,
            quantity: 1,
          ),
        ],
      );

      final orderMid = Order(
        id: 'ord-fifo-2',
        venueId: venueId,
        tableNumber: 12,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 10)),
        items: const [
          OrderItemSnapshot(
            id: 'li-2',
            orderId: 'ord-fifo-2',
            dishId: 'dish-2',
            dishNameSnapshot: 'Burger',
            dishPriceSnapshot: 1200,
            quantity: 1,
          ),
        ],
      );

      final repo = FakeOrderRepository(initialOrders: {
        'ord-fifo-1': orderOld,
        'ord-fifo-2': orderMid,
      });
      final customGateway = FakeTableLensGateway(orderRepo: repo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller, gateway: customGateway));
      await tester.pump();

      expect(controller.pendingOrders.length, 2);
      expect(controller.pendingOrders[0].id, 'ord-fifo-1');
      expect(controller.pendingOrders[1].id, 'ord-fifo-2');

      // Bump Order 1 (Table 4)
      await tester.tap(find.widgetWithText(ElevatedButton, 'MARK DONE  ✓').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();

      // Only Table 12 remains in queue
      expect(controller.pendingOrders.length, 1);
      expect(controller.pendingOrders[0].id, 'ord-fifo-2');

      // Floating Undo Banner must be visible with countdown
      expect(find.byType(FloatingUndoBanner), findsOneWidget);
      expect(find.text('Table 4 marked done.'), findsOneWidget);
      expect(find.text('UNDO (5s)'), findsOneWidget);

      // Tap UNDO within 5 seconds
      await tester.tap(find.byKey(const Key('undo-bump-button')));
      await tester.pump();

      // Floating Undo Banner dismissed
      expect(find.byType(FloatingUndoBanner), findsNothing);

      // Order 1 restored back to exact FIFO position (#1, ahead of Table 12)
      expect(controller.pendingOrders.length, 2);
      expect(controller.pendingOrders[0].id, 'ord-fifo-1');
      expect(controller.pendingOrders[1].id, 'ord-fifo-2');

      // Verify DB record status restored to pending and completedAt = null
      final restored = await customGateway.orderRepository.getOrderByToken('ord-fifo-1');
      expect(restored?.status, OrderStatus.pending);
      expect(restored?.completedAt, isNull);

      controller.dispose();
    });

    testWidgets('3b. 5-Second Floating Undo Banner: auto-dismisses after 5 seconds if not tapped',
        (tester) async {
      final now = DateTime.now();
      final order = Order(
        id: 'ord-dismiss-1',
        venueId: venueId,
        tableNumber: 3,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 5)),
        items: const [
          OrderItemSnapshot(
            id: 'li-d1',
            orderId: 'ord-dismiss-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Salad',
            dishPriceSnapshot: 800,
            quantity: 1,
          ),
        ],
      );

      final repo = FakeOrderRepository(initialOrders: {'ord-dismiss-1': order});
      final customGateway = FakeTableLensGateway(orderRepo: repo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller, gateway: customGateway));
      await tester.pump();

      // Bump
      await tester.tap(find.widgetWithText(ElevatedButton, 'MARK DONE  ✓'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();

      expect(find.byType(FloatingUndoBanner), findsOneWidget);
      expect(controller.hasActiveUndo, isTrue);

      // Advance timer by 5 seconds
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }

      // Banner should be auto-dismissed
      expect(find.byType(FloatingUndoBanner), findsNothing);
      expect(controller.hasActiveUndo, isFalse);

      controller.dispose();
    });

    testWidgets('4. Multi-Tablet Realtime Synchronization: Tablet B automatically dismisses and restores on stream events',
        (tester) async {
      final now = DateTime.now();
      final order1 = Order(
        id: 'ord-multi-1',
        venueId: venueId,
        tableNumber: 6,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 10)),
        items: const [
          OrderItemSnapshot(
            id: 'li-m1',
            orderId: 'ord-multi-1',
            dishId: 'd-1',
            dishNameSnapshot: 'Pizza',
            dishPriceSnapshot: 1000,
            quantity: 1,
          ),
        ],
      );

      final repo = FakeOrderRepository(initialOrders: {'ord-multi-1': order1});
      final sharedGateway = FakeTableLensGateway(orderRepo: repo);

      // Simulate Tablet A
      final tabletA = KitchenDashboardController(
        gateway: sharedGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      // Simulate Tablet B
      final tabletB = KitchenDashboardController(
        gateway: sharedGateway,
        venueId: venueId,
        audioAdapter: MemoryKitchenAudioAdapter(),
        wakeLockAdapter: MemoryScreenWakeLockAdapter(),
        fullscreenAdapter: MemoryFullscreenAdapter(),
      );

      await tabletA.initialize();
      await tabletB.initialize();

      expect(tabletA.pendingOrders.length, 1);
      expect(tabletB.pendingOrders.length, 1);

      // Tablet A marks order done
      await tabletA.markOrderDone('ord-multi-1');
      await tester.pump(const Duration(milliseconds: 50));

      // Tablet B's stream listener automatically receives update and dismisses order
      expect(tabletB.pendingOrders.length, 0);

      // Now Tablet A recalls the order
      await tabletA.recallOrder('ord-multi-1');
      await tester.pump(const Duration(milliseconds: 50));

      // Tablet B automatically receives the recalled order in its active queue
      expect(tabletB.pendingOrders.length, 1);
      expect(tabletB.pendingOrders[0].id, 'ord-multi-1');

      tabletA.dispose();
      tabletB.dispose();
    });

    testWidgets('5 & 6. Slide-Over History Drawer (440px wide) & Recall to Active operational control',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      final now = DateTime.now();
      final orderCompleted1 = Order(
        id: 'ord-hist-1',
        venueId: venueId,
        tableNumber: 4,
        status: OrderStatus.done,
        submittedAt: now.subtract(const Duration(minutes: 25)),
        completedAt: now.subtract(const Duration(minutes: 4)),
        items: const [
          OrderItemSnapshot(
            id: 'li-h1',
            orderId: 'ord-hist-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Margherita Pizza',
            dishPriceSnapshot: 12000,
            quantity: 2,
          ),
          OrderItemSnapshot(
            id: 'li-h2',
            orderId: 'ord-hist-1',
            dishId: 'dish-2',
            dishNameSnapshot: 'Caesar Salad',
            dishPriceSnapshot: 8000,
            quantity: 1,
          ),
        ],
      );

      final orderCompleted2 = Order(
        id: 'ord-hist-2',
        venueId: venueId,
        tableNumber: 9,
        status: OrderStatus.done,
        submittedAt: now.subtract(const Duration(minutes: 40)),
        completedAt: now.subtract(const Duration(minutes: 19)),
        items: const [
          OrderItemSnapshot(
            id: 'li-h3',
            orderId: 'ord-hist-2',
            dishId: 'dish-3',
            dishNameSnapshot: 'Lasagna Bolognese',
            dishPriceSnapshot: 15000,
            quantity: 1,
          ),
        ],
      );

      final repo = FakeOrderRepository(initialOrders: {
        'ord-hist-1': orderCompleted1,
        'ord-hist-2': orderCompleted2,
      });
      final customGateway = FakeTableLensGateway(orderRepo: repo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller, gateway: customGateway));
      await tester.pump();

      // Top bar badge reflects completed count (2)
      expect(find.text('History (2)'), findsOneWidget);

      // Tap on History (2) in header
      await tester.tap(find.text('History (2)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify History Drawer opened
      expect(find.byType(HistoryDrawer), findsOneWidget);
      final drawerSize = tester.getSize(find.byType(HistoryDrawer));
      expect(drawerSize.width, 440.0);

      // Verify Header details
      expect(find.text('COMPLETED ORDERS (TODAY)'), findsOneWidget);
      expect(find.text('2 orders completed today'), findsOneWidget);

      // Verify order cards content
      expect(find.text('Table 4'), findsOneWidget);
      expect(find.text('Table 9'), findsOneWidget);
      expect(find.textContaining('Margherita Pizza'), findsOneWidget);
      expect(find.textContaining('Caesar Salad'), findsOneWidget);
      expect(find.textContaining('Lasagna Bolognese'), findsOneWidget);

      // Check timestamps formatting: e.g. (4m ago) and (19m ago)
      expect(find.textContaining('4m ago'), findsOneWidget);
      expect(find.textContaining('19m ago'), findsOneWidget);

      // Verify RECALL TO ACTIVE button
      final recallButtons = find.widgetWithText(OutlinedButton, 'RECALL TO ACTIVE');
      expect(recallButtons, findsNWidgets(2));

      // Tap RECALL TO ACTIVE on Table 4 (ord-hist-1)
      await tester.tap(find.byKey(const Key('recall-order-ord-hist-1')));
      await tester.pump();

      // Table 4 is re-injected into pending active queue
      expect(controller.pendingOrders.any((o) => o.id == 'ord-hist-1'), isTrue);
      expect(controller.completedOrders.any((o) => o.id == 'ord-hist-1'), isFalse);
      expect(controller.completedCount, 1);

      // Confirmation snackbar shown
      expect(find.text('Table 4 recalled to active queue.'), findsOneWidget);

      // Close drawer
      await tester.tap(find.byKey(const Key('close-history-drawer-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Live grid now displays TABLE 4
      expect(find.text('TABLE 4'), findsOneWidget);
      expect(find.text('History (1)'), findsOneWidget);

      controller.dispose();
    });
  });
}
