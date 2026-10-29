import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/core/domain/models/order_draft.dart';
import 'package:ar_menu/core/domain/models/dish.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/features/kitchen/controllers/kitchen_dashboard_controller.dart';
import 'package:ar_menu/features/kitchen/services/kitchen_audio_adapter.dart';
import 'package:ar_menu/features/kitchen/services/screen_wake_lock_adapter.dart';
import 'package:ar_menu/features/kitchen/services/fullscreen_adapter.dart';

void main() {
  group('Seam 1: KitchenDashboardController Unit Tests', () {
    late FakeTableLensGateway gateway;
    late MemoryKitchenAudioAdapter audioAdapter;
    late MemoryScreenWakeLockAdapter wakeLockAdapter;
    late MemoryFullscreenAdapter fullscreenAdapter;
    late String venueId;

    final now = DateTime(2026, 10, 29, 18, 30, 0);

    setUp(() async {
      venueId = 'v-demo-kitchen';
      gateway = FakeTableLensGateway();
      audioAdapter = MemoryKitchenAudioAdapter();
      wakeLockAdapter = MemoryScreenWakeLockAdapter();
      fullscreenAdapter = MemoryFullscreenAdapter();
    });

    test('maintains strict FIFO order (oldest submitted order at position #1)', () async {
      final orderOld = Order(
        id: 'ord-old',
        venueId: venueId,
        tableNumber: 4,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 25)),
        items: const [
          OrderItemSnapshot(
            id: 'li-1',
            orderId: 'ord-old',
            dishId: 'd-1',
            dishNameSnapshot: 'Margherita Pizza',
            dishPriceSnapshot: 1200,
            quantity: 2,
          ),
        ],
      );

      final orderMid = Order(
        id: 'ord-mid',
        venueId: venueId,
        tableNumber: 12,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 12)),
        items: const [
          OrderItemSnapshot(
            id: 'li-2',
            orderId: 'ord-mid',
            dishId: 'd-2',
            dishNameSnapshot: 'Penne Arrabbiata',
            dishPriceSnapshot: 1400,
            quantity: 1,
          ),
        ],
      );

      final orderNew = Order(
        id: 'ord-new',
        venueId: venueId,
        tableNumber: 2,
        status: OrderStatus.pending,
        submittedAt: now.subtract(const Duration(minutes: 2)),
        items: const [
          OrderItemSnapshot(
            id: 'li-3',
            orderId: 'ord-new',
            dishId: 'd-3',
            dishNameSnapshot: 'Tiramisu',
            dishPriceSnapshot: 800,
            quantity: 1,
          ),
        ],
      );

      final orderRepo = FakeOrderRepository(initialOrders: {
        'ord-new': orderNew,
        'ord-old': orderOld,
        'ord-mid': orderMid,
      });

      final customGateway = FakeTableLensGateway(orderRepo: orderRepo);

      final controller = KitchenDashboardController(
        gateway: customGateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();

      expect(controller.pendingOrders.length, 3);
      // Strict FIFO: orderOld (25m ago) must be first, then orderMid (12m ago), then orderNew (2m ago)
      expect(controller.pendingOrders[0].id, 'ord-old');
      expect(controller.pendingOrders[1].id, 'ord-mid');
      expect(controller.pendingOrders[2].id, 'ord-new');

      controller.dispose();
    });

    test('computes elapsed wait duration and 3-tier urgency correctly (<10m green, 10-20m amber, >=20m red)', () {
      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      final tNormal = now.subtract(const Duration(minutes: 5, seconds: 23));
      final tWarning = now.subtract(const Duration(minutes: 14, seconds: 45));
      final tCritical = now.subtract(const Duration(minutes: 22, seconds: 10));

      expect(controller.getUrgency(tNormal, now: now), OrderUrgency.normal);
      expect(controller.getUrgency(tWarning, now: now), OrderUrgency.warning);
      expect(controller.getUrgency(tCritical, now: now), OrderUrgency.critical);

      expect(controller.formatElapsedWaitTime(controller.getElapsedWaitTime(tNormal, now: now)), '05:23');
      expect(controller.formatElapsedWaitTime(controller.getElapsedWaitTime(tWarning, now: now)), '14:45');
      expect(controller.formatElapsedWaitTime(controller.getElapsedWaitTime(tCritical, now: now)), '22:10');

      // Boundary tests
      final t9m59s = now.subtract(const Duration(minutes: 9, seconds: 59));
      final t10m00s = now.subtract(const Duration(minutes: 10, seconds: 0));
      final t19m59s = now.subtract(const Duration(minutes: 19, seconds: 59));
      final t20m00s = now.subtract(const Duration(minutes: 20, seconds: 0));

      expect(controller.getUrgency(t9m59s, now: now), OrderUrgency.normal);
      expect(controller.getUrgency(t10m00s, now: now), OrderUrgency.warning);
      expect(controller.getUrgency(t19m59s, now: now), OrderUrgency.warning);
      expect(controller.getUrgency(t20m00s, now: now), OrderUrgency.critical);

      controller.dispose();
    });

    test('startShift unlocks audio context, requests screen wake lock, and sets isShiftStarted', () async {
      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();

      expect(controller.isShiftStarted, isFalse);
      expect(audioAdapter.unlockCallCount, 0);
      expect(wakeLockAdapter.requestCallCount, 0);

      await controller.startShift();

      expect(controller.isShiftStarted, isTrue);
      expect(audioAdapter.unlockCallCount, 1);
      expect(wakeLockAdapter.requestCallCount, 1);
      expect(wakeLockAdapter.isLocked, isTrue);

      controller.dispose();
    });

    test('plays synthesized chime when a new order arrives only if shift is started and unmuted', () async {
      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      await controller.initialize();
      expect(audioAdapter.playAlertCallCount, 0);

      // Submit an order while shift is not started -> no chime
      await gateway.orderRepository.submitOrder(
        OrderDraft(
          venueId: venueId,
          tableNumber: 1,
          items: const [
            OrderDraftItem(
              dish: Dish(
                id: 'd-1',
                venueId: 'v-demo-kitchen',
                categoryId: 'c-1',
                name: 'Pizza',
                priceInPaise: 1000,
              ),
              quantity: 1,
            ),
          ],
        ),
      );

      await Future.delayed(const Duration(milliseconds: 20));
      expect(audioAdapter.playAlertCallCount, 0);

      // Now start shift
      await controller.startShift();

      // Submit second order -> chime MUST play
      await gateway.orderRepository.submitOrder(
        OrderDraft(
          venueId: venueId,
          tableNumber: 2,
          items: const [
            OrderDraftItem(
              dish: Dish(
                id: 'd-2',
                venueId: 'v-demo-kitchen',
                categoryId: 'c-1',
                name: 'Pasta',
                priceInPaise: 1200,
              ),
              quantity: 1,
            ),
          ],
        ),
      );

      await Future.delayed(const Duration(milliseconds: 20));
      expect(audioAdapter.playAlertCallCount, 1);

      // Now mute audio
      await controller.toggleSound();
      expect(controller.isMuted, isTrue);

      // Submit third order while muted -> chime should NOT play
      await gateway.orderRepository.submitOrder(
        OrderDraft(
          venueId: venueId,
          tableNumber: 3,
          items: const [
            OrderDraftItem(
              dish: Dish(
                id: 'd-3',
                venueId: 'v-demo-kitchen',
                categoryId: 'c-1',
                name: 'Salad',
                priceInPaise: 800,
              ),
              quantity: 1,
            ),
          ],
        ),
      );

      await Future.delayed(const Duration(milliseconds: 20));
      expect(audioAdapter.playAlertCallCount, 1); // still 1

      controller.dispose();
    });

    test('toggles line item plating checklist in local tablet memory', () async {
      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      expect(controller.isItemPlated('li-101'), isFalse);
      controller.toggleItemPlated('li-101');
      expect(controller.isItemPlated('li-101'), isTrue);
      controller.toggleItemPlated('li-101');
      expect(controller.isItemPlated('li-101'), isFalse);

      controller.dispose();
    });

    test('fullscreen toggle delegates to fullscreenAdapter', () async {
      final controller = KitchenDashboardController(
        gateway: gateway,
        venueId: venueId,
        audioAdapter: audioAdapter,
        wakeLockAdapter: wakeLockAdapter,
        fullscreenAdapter: fullscreenAdapter,
      );

      expect(fullscreenAdapter.toggleCallCount, 0);
      await controller.toggleFullscreen();
      expect(fullscreenAdapter.toggleCallCount, 1);

      controller.dispose();
    });
  });
}
