import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/dish.dart';
import 'package:ar_menu/core/domain/models/menu_category.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/core/domain/models/order_draft.dart';
import 'package:ar_menu/core/domain/models/restaurant_table.dart';
import 'package:ar_menu/core/domain/models/venue.dart';
import 'package:ar_menu/core/domain/models/venue_theme.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/features/ar_viewer/controllers/customer_ar_viewer_controller.dart';
import 'package:ar_menu/features/ar_viewer/services/order_storage_adapter.dart';

void main() {
  group('Seam 2: CustomerArViewerController Cart & Order Submission Tests', () {
    late Venue sampleVenue;
    late RestaurantTable sampleTable;
    late List<MenuCategory> sampleCategories;
    late List<Dish> sampleDishes;
    late Dish dish1;
    late Dish dish2SoldOut;
    late Dish dish3;
    late FakeTableLensGateway gateway;
    late MemoryOrderStorageAdapter storageAdapter;
    late CustomerArViewerController controller;

    setUp(() {
      sampleVenue = Venue(
        id: 'v-bistro',
        name: 'The French Bistro',
        slug: 'french-bistro',
        primaryColor: '#FF5722',
        createdAt: DateTime.now(),
      );

      sampleTable = RestaurantTable(
        id: 'tbl-42',
        venueId: 'v-bistro',
        tableNumber: 4,
        createdAt: DateTime.now(),
      );

      sampleCategories = const [
        MenuCategory(id: 'cat-1', venueId: 'v-bistro', name: 'Starters', sortOrder: 10),
      ];

      dish1 = const Dish(
        id: 'dish-1',
        venueId: 'v-bistro',
        categoryId: 'cat-1',
        name: 'Truffle Fries',
        description: 'Crispy fries with truffle oil',
        priceInPaise: 25000, // ₹250.00
        isAvailable: true,
        sortOrder: 10,
      );

      dish2SoldOut = const Dish(
        id: 'dish-2',
        venueId: 'v-bistro',
        categoryId: 'cat-1',
        name: 'Lobster Bisque',
        description: 'Fresh Maine lobster',
        priceInPaise: 65000, // ₹650.00
        isAvailable: false, // Sold Out
        sortOrder: 20,
      );

      dish3 = const Dish(
        id: 'dish-3',
        venueId: 'v-bistro',
        categoryId: 'cat-1',
        name: 'Duck Confit',
        description: 'Slow-cooked duck leg',
        priceInPaise: 82000, // ₹820.00
        isAvailable: true,
        sortOrder: 30,
      );

      sampleDishes = [dish1, dish2SoldOut, dish3];
      gateway = FakeTableLensGateway();
      storageAdapter = MemoryOrderStorageAdapter();

      controller = CustomerArViewerController(
        venue: sampleVenue,
        table: sampleTable,
        theme: VenueTheme.fromHex('#FF5722'),
        categories: sampleCategories,
        dishes: sampleDishes,
        orderRepository: gateway.orderRepository,
        storageAdapter: storageAdapter,
      );
    });

    test('initializes with empty cart', () {
      expect(controller.cartItems, isEmpty);
      expect(controller.cartItemCount, 0);
      expect(controller.cartSubtotalPaise, 0);
      expect(controller.cartTotalPaise, 0);
      expect(controller.isCartEmpty, isTrue);
      expect(controller.activeOrder, isNull);
    });

    test('addToCart increments item count and adds line items', () {
      controller.addToCart(dish1);
      expect(controller.cartItemCount, 1);
      expect(controller.cartItems.length, 1);
      expect(controller.cartItems.first.dish.name, 'Truffle Fries');
      expect(controller.cartItems.first.quantity, 1);

      // Adding same dish again increments quantity
      controller.addToCart(dish1);
      expect(controller.cartItemCount, 2);
      expect(controller.cartItems.length, 1);
      expect(controller.cartItems.first.quantity, 2);
    });

    test('addToCart ignores sold-out dishes', () {
      controller.addToCart(dish2SoldOut);
      expect(controller.cartItems, isEmpty);
      expect(controller.cartItemCount, 0);
    });

    test('inline quantity steppers increment, decrement, and remove item at 0', () {
      controller.addToCart(dish1);
      controller.addToCart(dish3);
      expect(controller.cartItemCount, 2);

      // Increment dish1 (index 0)
      controller.updateQuantity(0, 3);
      expect(controller.cartItems[0].quantity, 3);
      expect(controller.cartItemCount, 4);

      // Decrement dish1
      controller.updateQuantity(0, 2);
      expect(controller.cartItems[0].quantity, 2);

      // Decrement dish3 (index 1) to 0 -> removes from cart
      controller.updateQuantity(1, 0);
      expect(controller.cartItems.length, 1);
      expect(controller.cartItems[0].dish.id, 'dish-1');
      expect(controller.cartItemCount, 2);
    });

    test('per-item special request text is saved to line item state', () {
      controller.addToCart(dish1, specialRequest: 'Extra crispy, no salt');
      expect(controller.cartItems.first.specialRequest, 'Extra crispy, no salt');

      // Update special request
      controller.updateSpecialRequest(0, 'Extra parmesan instead');
      expect(controller.cartItems.first.specialRequest, 'Extra parmesan instead');
    });

    test('subtotal and total calculated accurately from integer paise', () {
      // 2 x dish1 (25000) = 50000 paise
      // 1 x dish3 (82000) = 82000 paise
      // Total = 132000 paise (₹1,320.00)
      controller.addToCart(dish1, quantity: 2);
      controller.addToCart(dish3, quantity: 1);

      expect(controller.cartSubtotalPaise, 132000);
      expect(controller.cartTotalPaise, 132000);
    });

    test('submitOrder creates pending order, freezes snapshots, caches token and clears cart', () async {
      controller.addToCart(dish1, quantity: 2, specialRequest: 'extra truffles');
      controller.addToCart(dish3, quantity: 1);

      final result = await controller.submitOrder();
      expect(result, isNotNull);
      expect(result!.orderId, startsWith('ord-'));

      // Cart cleared in memory
      expect(controller.cartItems, isEmpty);
      expect(controller.cartItemCount, 0);

      // Active order set
      expect(controller.activeOrder, isNotNull);
      expect(controller.activeOrder!.status, OrderStatus.pending);
      expect(controller.activeOrder!.venueId, 'v-bistro');
      expect(controller.activeOrder!.tableNumber, 4);
      expect(controller.activeOrder!.tableId, 'tbl-42');
      expect(controller.activeOrder!.items.length, 2);

      // Snapshot verification: dish_name_snapshot & dish_price_snapshot
      final item1 = controller.activeOrder!.items[0];
      expect(item1.dishNameSnapshot, 'Truffle Fries');
      expect(item1.dishPriceSnapshot, 25000);
      expect(item1.quantity, 2);
      expect(item1.specialRequest, 'extra truffles');

      final item2 = controller.activeOrder!.items[1];
      expect(item2.dishNameSnapshot, 'Duck Confit');
      expect(item2.dishPriceSnapshot, 82000);
      expect(item2.quantity, 1);

      // Storage token verification under {venue_id}_{table_number}
      final cachedToken = await storageAdapter.getOrderToken(
        venueId: 'v-bistro',
        tableNumber: 4,
      );
      expect(cachedToken, result.orderId);
    });

    test('network error during submission preserves cart in memory and offers retry', () async {
      // Create a repository that throws on submit
      final failingRepo = FailingOrderRepository();
      final failingController = CustomerArViewerController(
        venue: sampleVenue,
        table: sampleTable,
        theme: VenueTheme.fromHex('#FF5722'),
        categories: sampleCategories,
        dishes: sampleDishes,
        orderRepository: failingRepo,
        storageAdapter: storageAdapter,
      );

      failingController.addToCart(dish1, quantity: 2);
      expect(failingController.cartItemCount, 2);

      // Attempt submit -> throws network error
      final result = await failingController.submitOrder();
      expect(result, isNull);

      // Cart is strictly preserved in memory!
      expect(failingController.cartItemCount, 2);
      expect(failingController.cartItems.length, 1);
      expect(failingController.submissionError, isNotNull);

      // Now fix network and retry
      failingRepo.shouldFail = false;
      final retryResult = await failingController.retrySubmitOrder();
      expect(retryResult, isNotNull);
      expect(failingController.cartItems, isEmpty);
      expect(failingController.submissionError, isNull);
      expect(failingController.activeOrder, isNotNull);
    });

    test('hydrateExistingOrder detects cached token and hydrates active order', () async {
      // Pre-seed an order in gateway and token in storage
      final preDraft = OrderDraft(
        venueId: 'v-bistro',
        tableNumber: 4,
        tableId: 'tbl-42',
        items: [OrderDraftItem(dish: dish1, quantity: 1)],
      );
      final submitted = await gateway.orderRepository.submitOrder(preDraft);

      await storageAdapter.saveOrderToken(
        venueId: 'v-bistro',
        tableNumber: 4,
        orderId: submitted.orderId,
      );

      // A fresh controller scanning the QR code
      final freshController = CustomerArViewerController(
        venue: sampleVenue,
        table: sampleTable,
        theme: VenueTheme.fromHex('#FF5722'),
        categories: sampleCategories,
        dishes: sampleDishes,
        orderRepository: gateway.orderRepository,
        storageAdapter: storageAdapter,
      );

      expect(freshController.activeOrder, isNull);

      await freshController.hydrateExistingOrder();

      expect(freshController.activeOrder, isNotNull);
      expect(freshController.activeOrder!.id, submitted.orderId);
      expect(freshController.activeOrder!.tableNumber, 4);
      expect(freshController.activeOrder!.items.first.dishNameSnapshot, 'Truffle Fries');
    });
  });
}

class FailingOrderRepository extends FakeOrderRepository {
  bool shouldFail = true;

  @override
  Future<OrderSubmissionResult> submitOrder(OrderDraft draft) async {
    if (shouldFail) {
      throw Exception('SocketException: Connection refused (network failure)');
    }
    return super.submitOrder(draft);
  }
}
