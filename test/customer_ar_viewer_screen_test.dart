import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/dish.dart';
import 'package:ar_menu/core/domain/models/order_draft.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/screens/customer_ar_viewer_screen.dart';
import 'package:ar_menu/core/presentation/screens/venue_not_found_screen.dart';
import 'package:ar_menu/core/presentation/screens/table_not_found_screen.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import 'package:ar_menu/features/ar_viewer/services/camera_permission_adapter.dart';
import 'package:ar_menu/features/ar_viewer/services/model_viewer_adapter.dart';
import 'package:ar_menu/features/ar_viewer/services/order_storage_adapter.dart';

class MockCameraPermissionAdapter implements CameraPermissionAdapter {
  bool shouldGrant;
  int requestCount = 0;

  MockCameraPermissionAdapter({this.shouldGrant = true});

  @override
  Future<bool> requestCameraPermission() async {
    requestCount++;
    return shouldGrant;
  }
}

class MockModelViewerAdapter implements ModelViewerAdapter {
  String? lastSrc;
  String? lastIosSrc;
  bool? lastAutoRotate;
  int buildCount = 0;

  @override
  Widget buildModelViewer({
    required String src,
    String? iosSrc,
    bool autoRotate = true,
    double autoRotateDelay = 0,
    bool cameraControls = true,
    Key? key,
  }) {
    lastSrc = src;
    lastIosSrc = iosSrc;
    lastAutoRotate = autoRotate;
    buildCount++;
    return Container(
      key: key,
      child: Container(
        key: const ValueKey('mock-model-viewer'),
        child: Text('3D Model: $src'),
      ),
    );
  }
}

void main() {
  group('Seam 3: CustomerArViewerScreen UI, Fallbacks & Error Screens Tests', () {
    late FakeTableLensGateway gateway;
    late MockCameraPermissionAdapter cameraAdapter;
    late MockModelViewerAdapter modelAdapter;

    late MemoryOrderStorageAdapter storageAdapter;

    setUp(() async {
      cameraAdapter = MockCameraPermissionAdapter(shouldGrant: true);
      modelAdapter = MockModelViewerAdapter();
      storageAdapter = MemoryOrderStorageAdapter();

      gateway = FakeTableLensGateway();

      // Configure a test venue with custom primary color and logo
      await gateway.authService.updateVenueSettings(
        venueId: 'v-demo-kitchen',
        name: 'Demo Kitchen',
        primaryColor: '#DC2626', // Bistro Crimson
        logoPath: 'v-demo-kitchen/logo.png',
      );

      // Add a sold out dish and a photo-only dish into menu
      await gateway.menuRepository.saveDish(
        const Dish(
          id: 'dish-photo-only',
          venueId: 'v-demo-kitchen',
          categoryId: 'cat-starters',
          name: 'Bruschetta Trio',
          description: 'Toasted ciabatta with heirloom tomatoes',
          priceInPaise: 32000,
          modelGlbPath: null, // No 3D model -> Photo fallback
          photoPath: 'v-demo-kitchen/bruschetta.jpg',
          isAvailable: true,
          sortOrder: 20,
        ),
      );

      await gateway.menuRepository.saveDish(
        const Dish(
          id: 'dish-sold-out',
          venueId: 'v-demo-kitchen',
          categoryId: 'cat-starters',
          name: 'Special Caviar Tartlet',
          description: 'Oscietra caviar, creme fraiche',
          priceInPaise: 95000,
          modelGlbPath: 'v-demo-kitchen/caviar.glb',
          photoPath: 'v-demo-kitchen/caviar.jpg',
          isAvailable: false, // Sold out!
          sortOrder: 30,
        ),
      );
    });

    Widget createTestableWidget({
      required String venueSlug,
      required int tableNumber,
      OrderStorageAdapter? customStorageAdapter,
    }) {
      return MaterialApp(
        home: TableLensGatewayScope(
          gateway: gateway,
          child: CustomerArViewerScreen(
            venueSlug: venueSlug,
            tableNumber: tableNumber,
            cameraAdapter: cameraAdapter,
            modelViewerAdapter: modelAdapter,
            storageAdapter: customStorageAdapter ?? storageAdapter,
          ),
        ),
      );
    }

    testWidgets('renders VenueNotFoundScreen when venue slug is invalid', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'unknown-bistro', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      expect(find.byType(VenueNotFoundScreen), findsOneWidget);
      expect(find.text('Venue Not Found'), findsOneWidget);
      expect(find.textContaining('unknown-bistro'), findsOneWidget);
    });

    testWidgets('renders TableNotFoundScreen when table number does not exist', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 999),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TableNotFoundScreen), findsOneWidget);
      expect(find.text('Table Not Found'), findsOneWidget);
      expect(find.textContaining('999'), findsOneWidget);
    });

    testWidgets('hydrates venue, table badge, category pills, and 3D model stage', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      // Header verification: Table 1 badge
      expect(find.text('TABLE 1'), findsOneWidget);

      // Category pills verification
      expect(find.text('Starters'), findsOneWidget);
      expect(find.text('Mains'), findsOneWidget);

      // First dish verification: Crispy Truffle Fries (₹250.00)
      expect(find.text('Crispy Truffle Fries'), findsOneWidget);
      expect(find.text('₹250.00'), findsOneWidget);
      expect(find.text('+ Add'), findsOneWidget);

      // 3D Model loaded via adapter
      expect(modelAdapter.buildCount, greaterThanOrEqualTo(1));
      expect(modelAdapter.lastSrc, contains('dish-1.glb'));
    });

    testWidgets('tapping category pill switches active category and resets dish index to 0', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      expect(find.text('Crispy Truffle Fries'), findsOneWidget);

      // Tap 'Mains' category pill
      await tester.tap(find.text('Mains'));
      await tester.pumpAndSettle();

      // First dish in Mains: Classic Smash Burger (₹420.00)
      expect(find.text('Classic Smash Burger'), findsOneWidget);
      expect(find.text('₹420.00'), findsOneWidget);
    });

    testWidgets('horizontal swipe advances dishes within category', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      expect(find.text('Crispy Truffle Fries'), findsOneWidget);

      // Fling / drag horizontally to the left (> 40px)
      await tester.drag(find.byType(CustomerArViewerScreen), const Offset(-100, 0));
      await tester.pumpAndSettle();

      // Should advance to second dish: Bruschetta Trio
      expect(find.text('Bruschetta Trio'), findsOneWidget);
    });

    testWidgets('renders high-resolution photo fallback when dish has no 3D model', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      // Swipe to second dish: Bruschetta Trio (has null modelGlbPath)
      await tester.drag(find.byType(CustomerArViewerScreen), const Offset(-100, 0));
      await tester.pumpAndSettle();

      expect(find.text('Bruschetta Trio'), findsOneWidget);
      // Photo fallback indicator or image present
      expect(find.byKey(const ValueKey('dish-photo-fallback')), findsOneWidget);
    });

    testWidgets('sold-out dish renders translucent Sold Out badge and disabled add button', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      // Swipe twice to reach: Special Caviar Tartlet (isAvailable: false)
      await tester.drag(find.byType(CustomerArViewerScreen), const Offset(-100, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomerArViewerScreen), const Offset(-100, 0));
      await tester.pumpAndSettle();

      expect(find.text('Special Caviar Tartlet'), findsOneWidget);
      expect(find.text('Sold Out'), findsAtLeastNWidgets(1));

      // The add button should be disabled
      final addButtonFinder = find.byKey(const ValueKey('add-to-cart-button'));
      expect(addButtonFinder, findsOneWidget);
      final elevatedButton = tester.widget<ElevatedButton>(addButtonFinder);
      expect(elevatedButton.onPressed, isNull);
    });

    testWidgets('camera permission denied transitions to Studio 3D Backdrop Mode without error popups', (tester) async {
      cameraAdapter = MockCameraPermissionAdapter(shouldGrant: false);

      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      // Should render Studio 3D Backdrop Mode
      expect(find.byKey(const ValueKey('studio-3d-backdrop')), findsOneWidget);
      // Dish card and 3D model stage are still fully interactive
      expect(find.text('Crispy Truffle Fries'), findsOneWidget);
      expect(find.byKey(const ValueKey('mock-model-viewer')), findsOneWidget);
    });

    testWidgets('Add to Cart button increments cart and animated badge on Floating Cart FAB', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      // Check FAB initial badge count: 0
      expect(find.byKey(const ValueKey('cart-fab')), findsOneWidget);
      expect(find.text('0'), findsOneWidget);

      // Tap Add to Cart on active dish (Crispy Truffle Fries)
      final addButton = find.byKey(const ValueKey('add-to-cart-button'));
      expect(addButton, findsOneWidget);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      // Badge increments to 1
      expect(find.text('1'), findsOneWidget);

      // Tap Add to Cart again
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      // Badge increments to 2
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('Tapping FAB opens cart bottom sheet and Send to Kitchen submits order with frozen snapshots', (tester) async {
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      // Add active dish (Crispy Truffle Fries) to cart
      await tester.tap(find.byKey(const ValueKey('add-to-cart-button')));
      await tester.pumpAndSettle();

      // Tap Floating Cart FAB to slide up cart bottom sheet
      await tester.tap(find.byKey(const ValueKey('cart-fab')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('cart-bottom-sheet')), findsOneWidget);
      expect(find.text('Crispy Truffle Fries'), findsWidgets);
      expect(find.byKey(const ValueKey('send-to-kitchen-button')), findsOneWidget);

      // Tap Send to Kitchen
      await tester.tap(find.byKey(const ValueKey('send-to-kitchen-button')));
      await tester.pumpAndSettle();

      // Celebration modal is displayed with Table Number and Prep Time
      expect(find.byKey(const ValueKey('order-celebration-dialog')), findsOneWidget);
      expect(find.textContaining('Table 1'), findsWidgets);
      expect(find.textContaining('15–20 mins'), findsWidgets);

      // Token cached in storage under {venue_id}_{table_number}
      final cachedToken = await storageAdapter.getOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
      );
      expect(cachedToken, isNotNull);

      // Dismiss celebration dialog
      await tester.tap(find.byKey(const ValueKey('celebration-dismiss-button')));
      await tester.pumpAndSettle();

      // Rescan / Active order banner is now visible on the screen!
      expect(find.byKey(const ValueKey('active-order-banner')), findsOneWidget);
    });

    testWidgets('Re-scanning table QR code detects existing cached order in localStorage and presents order summary', (tester) async {
      // Pre-seed an order and cache token in storage
      const preDraft = OrderDraft(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        tableId: 'tbl-1',
        items: [
          OrderDraftItem(
            dish: Dish(
              id: 'dish-1',
              venueId: 'v-demo-kitchen',
              categoryId: 'cat-starters',
              name: 'Crispy Truffle Fries',
              description: 'Hand-cut fries',
              priceInPaise: 25000,
              isAvailable: true,
              sortOrder: 10,
            ),
            quantity: 2,
            specialRequest: 'well done',
          ),
        ],
      );
      final submitted = await gateway.orderRepository.submitOrder(preDraft);
      await storageAdapter.saveOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        orderId: submitted.orderId,
      );

      // Mount screen (simulating customer re-scanning table QR code)
      await tester.pumpWidget(
        createTestableWidget(venueSlug: 'demo-kitchen', tableNumber: 1),
      );
      await tester.pumpAndSettle();

      // Active order banner is immediately visible on load!
      expect(find.byKey(const ValueKey('active-order-banner')), findsOneWidget);
      expect(find.textContaining('Table 1'), findsWidgets);

      // Tapping View Order opens the bottom sheet with active order summary
      await tester.tap(find.byKey(const ValueKey('view-active-order-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('active-order-summary-view')), findsOneWidget);
      expect(find.text('Crispy Truffle Fries'), findsWidgets);
      expect(find.text('Note: well done'), findsOneWidget);
      expect(find.textContaining('15–20 mins'), findsWidgets);
      expect(find.text('Your cart is empty'), findsNothing);
    });
  });
}
