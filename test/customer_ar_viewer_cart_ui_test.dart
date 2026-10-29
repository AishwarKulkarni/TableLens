import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/dish.dart';
import 'package:ar_menu/core/domain/models/menu_category.dart';
import 'package:ar_menu/core/domain/models/order_draft.dart';
import 'package:ar_menu/core/domain/models/restaurant_table.dart';
import 'package:ar_menu/core/domain/models/venue.dart';
import 'package:ar_menu/core/domain/models/venue_theme.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/features/ar_viewer/controllers/customer_ar_viewer_controller.dart';
import 'package:ar_menu/features/ar_viewer/presentation/widgets/cart_bottom_sheet.dart';
import 'package:ar_menu/features/ar_viewer/presentation/widgets/cart_floating_action_button.dart';
import 'package:ar_menu/features/ar_viewer/services/order_storage_adapter.dart';

void main() {
  group('Seam 3: Customer AR Viewer Cart UI & Bottom Sheet Tests', () {
    late Venue sampleVenue;
    late RestaurantTable sampleTable;
    late List<MenuCategory> sampleCategories;
    late Dish dish1;
    late Dish dish2;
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
        id: 'tbl-1',
        venueId: 'v-bistro',
        tableNumber: 1,
        createdAt: DateTime.now(),
      );

      sampleCategories = const [
        MenuCategory(id: 'cat-1', venueId: 'v-bistro', name: 'Starters', sortOrder: 10),
      ];

      dish1 = const Dish(
        id: 'dish-1',
        venueId: 'v-bistro',
        categoryId: 'cat-1',
        name: 'Crispy Truffle Fries',
        description: 'Tossed with truffle oil',
        priceInPaise: 25000, // ₹250.00
        isAvailable: true,
        sortOrder: 10,
      );

      dish2 = const Dish(
        id: 'dish-2',
        venueId: 'v-bistro',
        categoryId: 'cat-1',
        name: 'Smash Burger',
        description: 'Double beef patty',
        priceInPaise: 42000, // ₹420.00
        isAvailable: true,
        sortOrder: 20,
      );

      gateway = FakeTableLensGateway();
      storageAdapter = MemoryOrderStorageAdapter();

      controller = CustomerArViewerController(
        venue: sampleVenue,
        table: sampleTable,
        theme: VenueTheme.fromHex('#FF5722'),
        categories: sampleCategories,
        dishes: [dish1, dish2],
        orderRepository: gateway.orderRepository,
        storageAdapter: storageAdapter,
      );
    });

    Widget createTestApp(Widget child) {
      return MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: child,
        ),
      );
    }

    testWidgets('CartFloatingActionButton renders with animated item count badge', (tester) async {
      await tester.pumpWidget(createTestApp(
        AnimatedBuilder(
          animation: controller,
          builder: (context, _) => CartFloatingActionButton(
            controller: controller,
            theme: controller.theme,
            onPressed: () {},
          ),
        ),
      ));

      // Initially empty badge
      expect(find.byKey(const ValueKey('cart-fab')), findsOneWidget);
      expect(find.text('0'), findsOneWidget);

      // Add item to cart -> badge increments
      controller.addToCart(dish1, quantity: 2);
      await tester.pumpAndSettle();

      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('CartBottomSheet displays line items, quantity steppers, special instructions, and totals', (tester) async {
      controller.addToCart(dish1, quantity: 1);
      controller.addToCart(dish2, quantity: 2, specialRequest: 'no onions');

      await tester.pumpWidget(createTestApp(
        CartBottomSheet(
          controller: controller,
          theme: controller.theme,
        ),
      ));

      // Dish names and prices
      expect(find.text('Crispy Truffle Fries'), findsOneWidget);
      expect(find.text('Smash Burger'), findsOneWidget);
      expect(find.text('₹250.00'), findsWidgets);
      expect(find.text('₹840.00'), findsWidgets); // 42000 * 2 = 84000 = ₹840.00

      // Subtotal & Total: 250 + 840 = ₹1,090.00 (109000 paise)
      expect(find.byKey(const ValueKey('cart-subtotal')), findsOneWidget);
      expect(find.byKey(const ValueKey('cart-total')), findsOneWidget);
      expect(find.text('₹1090.00'), findsWidgets);

      // Quantity steppers: increment dish1 from 1 to 2
      await tester.tap(find.byKey(const ValueKey('cart-qty-increment-0')));
      await tester.pumpAndSettle();
      expect(controller.cartItems[0].quantity, 2);

      // Decrement dish1 back to 1
      await tester.tap(find.byKey(const ValueKey('cart-qty-decrement-0')));
      await tester.pumpAndSettle();
      expect(controller.cartItems[0].quantity, 1);

      // Decrement dish1 to 0 -> item is removed
      await tester.tap(find.byKey(const ValueKey('cart-qty-decrement-0')));
      await tester.pumpAndSettle();
      expect(controller.cartItems.length, 1);
      expect(controller.cartItems.first.dish.id, 'dish-2');

      // Special request input
      final specialInput = find.byKey(const ValueKey('cart-special-request-0'));
      expect(specialInput, findsOneWidget);
      await tester.enterText(specialInput, 'extra spicy, no pickles');
      await tester.pumpAndSettle();
      expect(controller.cartItems.first.specialRequest, 'extra spicy, no pickles');
    });

    testWidgets('Send to Kitchen dispatches order, freezes snapshots, caches token, and displays celebration dialog', (tester) async {
      controller.addToCart(dish1, quantity: 1, specialRequest: 'extra dip');

      await tester.pumpWidget(createTestApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              CartBottomSheet.show(
                context: context,
                controller: controller,
                theme: controller.theme,
              );
            },
            child: const Text('Open Cart'),
          ),
        ),
      ));

      // Open cart bottom sheet
      await tester.tap(find.text('Open Cart'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('send-to-kitchen-button')), findsOneWidget);

      // Tap Send to Kitchen
      await tester.tap(find.byKey(const ValueKey('send-to-kitchen-button')));
      await tester.pumpAndSettle();

      // Celebration modal is displayed!
      expect(find.byKey(const ValueKey('order-celebration-dialog')), findsOneWidget);
      expect(find.textContaining('Table 1'), findsWidgets);
      expect(find.textContaining('15–20 mins'), findsWidgets);

      // In-memory cart cleared
      expect(controller.cartItems, isEmpty);

      // Storage token cached
      final token = await storageAdapter.getOrderToken(venueId: 'v-bistro', tableNumber: 1);
      expect(token, isNotNull);
    });

    testWidgets('Network error displays retry banner and preserves cart in memory', (tester) async {
      final failingRepo = FailingTestOrderRepository();
      final failController = CustomerArViewerController(
        venue: sampleVenue,
        table: sampleTable,
        theme: VenueTheme.fromHex('#FF5722'),
        categories: sampleCategories,
        dishes: [dish1],
        orderRepository: failingRepo,
        storageAdapter: storageAdapter,
      );

      failController.addToCart(dish1, quantity: 2);

      await tester.pumpWidget(createTestApp(
        CartBottomSheet(
          controller: failController,
          theme: failController.theme,
        ),
      ));

      // Tap Send to Kitchen
      await tester.tap(find.byKey(const ValueKey('send-to-kitchen-button')));
      await tester.pumpAndSettle();

      // Error banner with retry button appears
      expect(find.byKey(const ValueKey('cart-error-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('cart-retry-button')), findsOneWidget);

      // Cart is still intact!
      expect(failController.cartItems.length, 1);
      expect(failController.cartItemCount, 2);

      // Resolve network failure and retry
      failingRepo.shouldFail = false;
      await tester.tap(find.byKey(const ValueKey('cart-retry-button')));
      await tester.pumpAndSettle();

      expect(failController.cartItems, isEmpty);
      expect(failController.activeOrder, isNotNull);
    });

    testWidgets('Presents current order summary instead of empty cart on rescan', (tester) async {
      // Create pre-submitted order
      final preDraft = OrderDraft(
        venueId: 'v-bistro',
        tableNumber: 1,
        tableId: 'tbl-1',
        items: [
          OrderDraftItem(dish: dish1, quantity: 2, specialRequest: 'crispy'),
        ],
      );
      final submitted = await gateway.orderRepository.submitOrder(preDraft);

      // Cache token in storage
      await storageAdapter.saveOrderToken(
        venueId: 'v-bistro',
        tableNumber: 1,
        orderId: submitted.orderId,
      );

      final rescanController = CustomerArViewerController(
        venue: sampleVenue,
        table: sampleTable,
        theme: VenueTheme.fromHex('#FF5722'),
        categories: sampleCategories,
        dishes: [dish1, dish2],
        orderRepository: gateway.orderRepository,
        storageAdapter: storageAdapter,
      );

      // Hydrate from storage
      await rescanController.hydrateExistingOrder();
      expect(rescanController.activeOrder, isNotNull);

      // Open CartBottomSheet -> shows existing order summary instead of empty cart!
      await tester.pumpWidget(createTestApp(
        CartBottomSheet(
          controller: rescanController,
          theme: rescanController.theme,
        ),
      ));

      expect(find.byKey(const ValueKey('active-order-summary-view')), findsOneWidget);
      expect(find.textContaining('Table 1'), findsWidgets);
      expect(find.text('Crispy Truffle Fries'), findsOneWidget);
      expect(find.textContaining('15–20 mins'), findsWidgets);
      expect(find.text('Your cart is empty'), findsNothing);
    });
  });
}

class FailingTestOrderRepository extends FakeOrderRepository {
  bool shouldFail = true;

  @override
  Future<OrderSubmissionResult> submitOrder(OrderDraft draft) async {
    if (shouldFail) {
      throw Exception('Network disconnected');
    }
    return super.submitOrder(draft);
  }
}
