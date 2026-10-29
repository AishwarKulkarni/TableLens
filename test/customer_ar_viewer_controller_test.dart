import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/dish.dart';
import 'package:ar_menu/core/domain/models/menu_category.dart';
import 'package:ar_menu/core/domain/models/restaurant_table.dart';
import 'package:ar_menu/core/domain/models/venue.dart';
import 'package:ar_menu/core/domain/models/venue_theme.dart';
import 'package:ar_menu/features/ar_viewer/controllers/customer_ar_viewer_controller.dart';

void main() {
  group('Seam 2: CustomerArViewerController & Gesture Navigation Tests', () {
    late Venue sampleVenue;
    late RestaurantTable sampleTable;
    late List<MenuCategory> sampleCategories;
    late List<Dish> sampleDishes;
    late CustomerArViewerController controller;

    setUp(() {
      sampleVenue = Venue(
        id: 'v-demo',
        name: 'Demo Kitchen',
        slug: 'demo-kitchen',
        primaryColor: '#FF5722',
        createdAt: DateTime.now(),
      );

      sampleTable = RestaurantTable(
        id: 'tbl-1',
        venueId: 'v-demo',
        tableNumber: 1,
        createdAt: DateTime.now(),
      );

      sampleCategories = const [
        MenuCategory(id: 'cat-1', venueId: 'v-demo', name: 'Starters', sortOrder: 10),
        MenuCategory(id: 'cat-2', venueId: 'v-demo', name: 'Mains', sortOrder: 20),
      ];

      sampleDishes = const [
        Dish(
          id: 'dish-1',
          venueId: 'v-demo',
          categoryId: 'cat-1',
          name: 'Truffle Fries',
          description: 'Fries with truffle oil',
          priceInPaise: 25000,
          modelGlbPath: 'v-demo/dish-1.glb',
          modelUsdzPath: 'v-demo/dish-1.usdz',
          isAvailable: true,
          sortOrder: 10,
        ),
        Dish(
          id: 'dish-2',
          venueId: 'v-demo',
          categoryId: 'cat-1',
          name: 'Garlic Bread',
          description: 'Toasted baguette with garlic butter',
          priceInPaise: 18000,
          modelGlbPath: null, // Photo fallback dish!
          photoPath: 'v-demo/dish-2.jpg',
          isAvailable: false, // Sold out dish!
          sortOrder: 20,
        ),
        Dish(
          id: 'dish-3',
          venueId: 'v-demo',
          categoryId: 'cat-2',
          name: 'Smash Burger',
          description: 'Double beef patty',
          priceInPaise: 45000,
          modelGlbPath: 'v-demo/dish-3.glb',
          isAvailable: true,
          sortOrder: 10,
        ),
      ];

      controller = CustomerArViewerController(
        venue: sampleVenue,
        table: sampleTable,
        theme: VenueTheme.fromHex('#FF5722'),
        categories: sampleCategories,
        dishes: sampleDishes,
      );
    });

    test('initializes with first category and first dish', () {
      expect(controller.activeCategory.name, 'Starters');
      expect(controller.currentDish?.name, 'Truffle Fries');
      expect(controller.activeCategoryIndex, 0);
      expect(controller.activeDishIndex, 0);
      expect(controller.has3dModel, isTrue);
      expect(controller.isSoldOut, isFalse);
    });

    test('switches category and strictly resets dish index to 0', () {
      // Cycle to second dish in Starters
      controller.nextDish();
      expect(controller.activeDishIndex, 1);
      expect(controller.currentDish?.name, 'Garlic Bread');

      // Switch to Mains (index 1)
      controller.selectCategory(1);
      expect(controller.activeCategory.name, 'Mains');
      expect(controller.activeDishIndex, 0, reason: 'Category switch must reset dish index to 0');
      expect(controller.currentDish?.name, 'Smash Burger');
    });

    test('cycles dishes within current category via nextDish and previousDish', () {
      expect(controller.activeDishIndex, 0);

      controller.nextDish();
      expect(controller.activeDishIndex, 1);
      expect(controller.currentDish?.name, 'Garlic Bread');
      expect(controller.has3dModel, isFalse, reason: 'Garlic bread has no GLB, should trigger photo fallback');
      expect(controller.isSoldOut, isTrue, reason: 'Garlic bread is marked unavailable');

      // Next again wraps or stops at end (let's verify wrapping or clamp)
      controller.nextDish();
      expect(controller.activeDishIndex, 0); // Cycles back to 0

      // Previous wraps to last
      controller.previousDish();
      expect(controller.activeDishIndex, 1);
    });

    test('horizontal drag > 40px or velocity > 300 dp/s triggers dish cycling', () {
      expect(controller.activeDishIndex, 0);

      // Sub-threshold drag (< 40px, < 300 dp/s) does NOT change dish
      final subThresholdHandled = controller.handleSwipe(
        dragDistance: -20.0,
        velocity: const Velocity(pixelsPerSecond: Offset(-150, 0)),
      );
      expect(subThresholdHandled, isFalse);
      expect(controller.activeDishIndex, 0);

      // Distance threshold (> 40px drag to left -> next dish)
      final distanceHandled = controller.handleSwipe(
        dragDistance: -45.0,
        velocity: Velocity.zero,
      );
      expect(distanceHandled, isTrue);
      expect(controller.activeDishIndex, 1);

      // Velocity threshold (> 300 dp/s flick to right -> previous dish)
      final velocityHandled = controller.handleSwipe(
        dragDistance: 10.0, // distance alone is not enough
        velocity: const Velocity(pixelsPerSecond: Offset(350, 0)),
      );
      expect(velocityHandled, isTrue);
      expect(controller.activeDishIndex, 0);
    });

    test('camera permission denied transitions to Studio 3D Backdrop Mode', () {
      expect(controller.isStudioBackdropMode, isFalse);

      controller.setCameraPermission(granted: false);

      expect(controller.isStudioBackdropMode, isTrue);
      expect(controller.cameraPermissionGranted, isFalse);
    });
  });
}

