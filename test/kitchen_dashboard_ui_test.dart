import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/router/tablelens_router.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import 'package:ar_menu/features/kitchen/controllers/kitchen_dashboard_controller.dart';
import 'package:ar_menu/features/kitchen/presentation/screens/kitchen_dashboard_screen.dart';
import 'package:ar_menu/features/kitchen/services/kitchen_audio_adapter.dart';
import 'package:ar_menu/features/kitchen/services/screen_wake_lock_adapter.dart';
import 'package:ar_menu/features/kitchen/services/fullscreen_adapter.dart';

void main() {
  group('Seam 2: KitchenDashboardScreen UI & Integration Tests', () {
    late FakeTableLensGateway gateway;
    late MemoryKitchenAudioAdapter audioAdapter;
    late MemoryScreenWakeLockAdapter wakeLockAdapter;
    late MemoryFullscreenAdapter fullscreenAdapter;
    late String venueId;

    setUp(() {
      venueId = 'v-demo-kitchen';
      audioAdapter = MemoryKitchenAudioAdapter();
      wakeLockAdapter = MemoryScreenWakeLockAdapter();
      fullscreenAdapter = MemoryFullscreenAdapter();

      gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'usr-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );
    });

    Widget createTestWidget({
      required KitchenDashboardController controller,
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

    testWidgets('renders Start Shift modal initially and dismissing it unlocks audio and wake lock',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      // Start shift dialog should be visible
      expect(find.text('TABLELENS KITCHEN'), findsWidgets);
      expect(find.text('Ready for service?'), findsOneWidget);
      expect(find.text('START SHIFT'), findsOneWidget);
      expect(controller.isShiftStarted, isFalse);

      // Tap START SHIFT
      await tester.tap(find.text('START SHIFT'));
      await tester.pump();

      expect(controller.isShiftStarted, isTrue);
      expect(audioAdapter.unlockCallCount, 1);
      expect(wakeLockAdapter.requestCallCount, 1);
      expect(find.text('Ready for service?'), findsNothing);

      controller.dispose();
    });

    testWidgets('renders order cards in strict FIFO sequence with wait timers and table badges',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final orderOld = Order(
        id: 'ord-fifo-1',
        venueId: venueId,
        tableNumber: 4,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 15)),
        items: const [
          OrderItemSnapshot(
            id: 'li-1',
            orderId: 'ord-fifo-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Margherita Pizza',
            dishPriceSnapshot: 1200,
            quantity: 2,
          ),
        ],
      );

      final orderNew = Order(
        id: 'ord-fifo-2',
        venueId: venueId,
        tableNumber: 12,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 3)),
        items: const [
          OrderItemSnapshot(
            id: 'li-2',
            orderId: 'ord-fifo-2',
            dishId: 'dish-2',
            dishNameSnapshot: 'Tiramisu',
            dishPriceSnapshot: 800,
            quantity: 1,
          ),
        ],
      );

      final customRepo = FakeOrderRepository(initialOrders: {
        'ord-fifo-2': orderNew,
        'ord-fifo-1': orderOld,
      });

      final customGateway = FakeTableLensGateway(orderRepo: customRepo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift(); // Dismiss modal

      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      // Check Table Badges
      expect(find.text('TABLE 4'), findsOneWidget);
      expect(find.text('TABLE 12'), findsOneWidget);

      // Check dish snapshot names and quantities
      expect(find.text('Margherita Pizza'), findsOneWidget);
      expect(find.text('2x'), findsOneWidget);
      expect(find.text('Tiramisu'), findsOneWidget);
      expect(find.text('1x'), findsOneWidget);

      // Verify FIFO: TABLE 4 (15m old) comes before TABLE 12 (3m old) in the widget tree
      final table4Pos = tester.getTopLeft(find.text('TABLE 4'));
      final table12Pos = tester.getTopLeft(find.text('TABLE 12'));
      expect(table4Pos.dx, lessThan(table12Pos.dx));

      // Urgency indicators: TABLE 4 is Warning (15m), TABLE 12 is Normal (3m)
      expect(find.text('(Warning)'), findsOneWidget);
      expect(find.text('(Normal)'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('renders amber callout box with warning icon for special requests', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final orderWithSpecial = Order(
        id: 'ord-special-1',
        venueId: venueId,
        tableNumber: 7,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 4)),
        items: const [
          OrderItemSnapshot(
            id: 'li-special-1',
            orderId: 'ord-special-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Crispy Truffle Fries',
            dishPriceSnapshot: 25000,
            quantity: 1,
            specialRequest: 'Extra parmesan, dressing on the side',
          ),
        ],
      );

      final customRepo = FakeOrderRepository(initialOrders: {
        'ord-special-1': orderWithSpecial,
      });

      final customGateway = FakeTableLensGateway(orderRepo: customRepo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      expect(find.text('⚠️'), findsWidgets);
      expect(find.textContaining('SPECIAL REQUEST:'), findsOneWidget);
      expect(find.textContaining('Extra parmesan, dressing on the side'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('tapping dish line item strikes through text for in-memory prep tracking',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final order = Order(
        id: 'ord-plate-1',
        venueId: venueId,
        tableNumber: 9,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 2)),
        items: const [
          OrderItemSnapshot(
            id: 'li-plate-1',
            orderId: 'ord-plate-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Garlic Bread',
            dishPriceSnapshot: 600,
            quantity: 1,
          ),
        ],
      );

      final customRepo = FakeOrderRepository(initialOrders: {
        'ord-plate-1': order,
      });

      final customGateway = FakeTableLensGateway(orderRepo: customRepo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      expect(controller.isItemPlated('li-plate-1'), isFalse);

      // Tap on dish row
      await tester.tap(find.text('Garlic Bread'));
      await tester.pump();

      expect(controller.isItemPlated('li-plate-1'), isTrue);

      // Tap again to uncheck
      await tester.tap(find.text('Garlic Bread'));
      await tester.pump();

      expect(controller.isItemPlated('li-plate-1'), isFalse);

      controller.dispose();
    });

    testWidgets('tapping MARK DONE bumps order from live queue', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final order = Order(
        id: 'ord-bump-1',
        venueId: venueId,
        tableNumber: 3,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 6)),
        items: const [
          OrderItemSnapshot(
            id: 'li-bump-1',
            orderId: 'ord-bump-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Caesar Salad',
            dishPriceSnapshot: 1100,
            quantity: 1,
          ),
        ],
      );

      final customRepo = FakeOrderRepository(initialOrders: {
        'ord-bump-1': order,
      });

      final customGateway = FakeTableLensGateway(orderRepo: customRepo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      expect(find.text('TABLE 3'), findsOneWidget);
      expect(find.text('MARK DONE  ✓'), findsOneWidget);

      await tester.tap(find.text('MARK DONE  ✓'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();

      expect(find.text('TABLE 3'), findsNothing);
      expect(find.text('ALL ORDERS SERVED!'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('renders ALL ORDERS SERVED! celebration screen when queue is empty', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final emptyRepo = FakeOrderRepository(initialOrders: {});
      final customGateway = FakeTableLensGateway(orderRepo: emptyRepo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      expect(find.text('🎉'), findsOneWidget);
      expect(find.text('ALL ORDERS SERVED!'), findsOneWidget);
      expect(find.text('Kitchen is completely caught up.'), findsOneWidget);
      expect(find.text('Connected & listening for orders'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('sound toggle button toggles audio state between Sound On and Muted', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      expect(find.text('Sound On'), findsOneWidget);
      expect(controller.isMuted, isFalse);

      await tester.tap(find.text('Sound On'));
      await tester.pump();

      expect(find.text('Muted'), findsOneWidget);
      expect(controller.isMuted, isTrue);

      await tester.tap(find.text('Muted'));
      await tester.pump();

      expect(find.text('Sound On'), findsOneWidget);
      expect(controller.isMuted, isFalse);

      controller.dispose();
    });

    testWidgets('fullscreen toggle button delegates to fullscreenAdapter', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      await controller.startShift();

      await tester.pumpWidget(createTestWidget(controller: controller));
      await tester.pump();

      expect(fullscreenAdapter.toggleCallCount, 0);

      await tester.tap(find.text('Fullscreen'));
      await tester.pump();

      expect(fullscreenAdapter.toggleCallCount, 1);

      controller.dispose();
    });

    testWidgets('unauthenticated visitor to /kitchen is redirected to /login with redirect param',
        (tester) async {
      final unauthGateway = FakeTableLensGateway(initialUser: null);
      final router = TableLensRouter.createRouter(
        gateway: unauthGateway,
        initialLocation: '/kitchen',
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      // Should be redirected to /login?redirect=%2Fkitchen
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('TABLELENS KITCHEN'), findsNothing);
    });
  });
}
