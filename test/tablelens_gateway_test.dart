import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/menu_category.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/core/domain/models/order_draft.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';

void main() {
  group('Seam 1: FakeTableLensGateway Domain Gateway Tests', () {
    late FakeTableLensGateway gateway;

    setUp(() {
      gateway = FakeTableLensGateway();
    });

    test('initializes with seeded demo venue and categories', () async {
      final categories = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(categories, isNotEmpty);
      expect(categories.any((c) => c.name == 'Starters'), isTrue);
      expect(categories.any((c) => c.name == 'Mains'), isTrue);

      final starters = categories.firstWhere((c) => c.name == 'Starters');
      final dishes = await gateway.menuRepository.getDishes('v-demo-kitchen', categoryId: starters.id);
      expect(dishes, isNotEmpty);
      expect(dishes.first.priceInPaise, greaterThan(0));
    });

    test('auth service simulates guest, login, onboarding, and signout states', () async {
      expect(gateway.authService.currentUser, isNull);
      expect(gateway.authService.currentVenueId, isNull);

      // Sign in with demo owner
      final loginResult = await gateway.authService.signIn(
        email: 'owner@demokitchen.com',
        password: 'password123',
      );
      expect(loginResult.isSuccess, isTrue);
      expect(gateway.authService.currentUser?.email, 'owner@demokitchen.com');
      expect(gateway.authService.currentVenueId, 'v-demo-kitchen');

      // Sign out
      await gateway.authService.signOut();
      expect(gateway.authService.currentUser, isNull);
      expect(gateway.authService.currentVenueId, isNull);

      // Sign up new user (profile with venue_id == null)
      final signupResult = await gateway.authService.signUp(
        email: 'chef@newcafe.com',
        password: 'password123',
      );
      expect(signupResult.isSuccess, isTrue);
      expect(gateway.authService.currentUser?.email, 'chef@newcafe.com');
      expect(gateway.authService.currentVenueId, isNull); // pending onboarding

      // Onboarding: claim slug and create venue
      final newVenue = await gateway.authService.createVenueAndClaimSlug(
        name: 'Rustic Bistro',
        slug: 'rustic-bistro',
      );
      expect(newVenue.slug, 'rustic-bistro');
      expect(gateway.authService.currentVenueId, newVenue.id);

      // Reject duplicate slug or invalid slug format
      expect(
        () => gateway.authService.createVenueAndClaimSlug(name: 'Duplicate', slug: 'rustic-bistro'),
        throwsArgumentError,
      );
      expect(
        () => gateway.authService.createVenueAndClaimSlug(name: 'Bad Slug', slug: 'Rustic Bistro!'),
        throwsArgumentError,
      );
    });

    test('menu repository enforces category deletion safety when dishes exist', () async {
      final categories = await gateway.menuRepository.getCategories('v-demo-kitchen');
      final starters = categories.firstWhere((c) => c.name == 'Starters');

      // Attempting to delete category with dishes throws StateError
      expect(
        () => gateway.menuRepository.deleteCategory(starters.id),
        throwsStateError,
      );

      // Create an empty category and delete it successfully
      final emptyCategory = await gateway.menuRepository.saveCategory(
        const MenuCategory(
          id: 'cat-seasonal',
          venueId: 'v-demo-kitchen',
          name: 'Seasonal Specials',
          sortOrder: 50,
        ),
      );
      await gateway.menuRepository.deleteCategory(emptyCategory.id);
      final refreshed = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(refreshed.any((c) => c.id == emptyCategory.id), isFalse);
    });

    test('dish availability toggle updates dish state', () async {
      final dishes = await gateway.menuRepository.getDishes('v-demo-kitchen');
      final firstDish = dishes.first;
      expect(firstDish.isAvailable, isTrue);

      await gateway.menuRepository.toggleDishAvailability(
        dishId: firstDish.id,
        isAvailable: false,
      );

      final updatedDishes = await gateway.menuRepository.getDishes('v-demo-kitchen');
      final updatedDish = updatedDishes.firstWhere((d) => d.id == firstDish.id);
      expect(updatedDish.isAvailable, isFalse);
    });

    test('order submission freezes snapshot names and prices and emits active orders', () async {
      final dishes = await gateway.menuRepository.getDishes('v-demo-kitchen');
      final dish1 = dishes[0];
      final dish2 = dishes[1];

      final draft = OrderDraft(
        venueId: 'v-demo-kitchen',
        tableNumber: 4,
        items: [
          OrderDraftItem(
            dish: dish1,
            quantity: 2,
            specialRequest: 'Extra crispy',
          ),
          OrderDraftItem(
            dish: dish2,
            quantity: 1,
            specialRequest: null,
          ),
        ],
      );

      final submission = await gateway.orderRepository.submitOrder(draft);
      expect(submission.orderId, isNotEmpty);
      expect(submission.order.tableNumber, 4);
      expect(submission.order.status, OrderStatus.pending);
      expect(submission.order.items.length, 2);

      // Verify snapshots match frozen values
      expect(submission.order.items[0].dishNameSnapshot, dish1.name);
      expect(submission.order.items[0].dishPriceSnapshot, dish1.priceInPaise);
      expect(submission.order.items[0].quantity, 2);
      expect(submission.order.items[0].specialRequest, 'Extra crispy');

      // Verify order can be retrieved by token
      final fetched = await gateway.orderRepository.getOrderByToken(submission.orderId);
      expect(fetched?.id, submission.orderId);

      // Verify marking order done
      await gateway.orderRepository.markOrderDone(submission.orderId);
      final completed = await gateway.orderRepository.getOrderByToken(submission.orderId);
      expect(completed?.status, OrderStatus.done);

      // Verify recalling order to active
      await gateway.orderRepository.recallOrder(submission.orderId);
      final recalled = await gateway.orderRepository.getOrderByToken(submission.orderId);
      expect(recalled?.status, OrderStatus.pending);
    });

    test('storage service handles deterministically formatted paths', () async {
      final publicUrl = gateway.storageService.getAssetPublicUrl(
        bucket: 'dish-models',
        path: 'v-demo-kitchen/dish-1.glb',
      );
      expect(publicUrl, contains('dish-models/v-demo-kitchen/dish-1.glb'));

      final uploadResult = await gateway.storageService.uploadDishAsset(
        venueId: 'v-demo-kitchen',
        dishId: 'dish-1',
        bytes: [1, 2, 3],
        extension: 'glb',
      );
      expect(uploadResult, 'v-demo-kitchen/dish-1.glb');
    });
  });
}
