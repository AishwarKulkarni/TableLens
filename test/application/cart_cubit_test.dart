import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/cart_cubit.dart';
import 'package:table_lens/data/repositories/local_storage_cart_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/dish_modifier.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/repositories/cart_repository.dart';

class _DelayedCartRepository implements CartRepository {
  List<CartItem> stored;
  _DelayedCartRepository({this.stored = const []});

  @override
  Future<List<CartItem>> loadCart(String tableNumber) async {
    await Future<void>.delayed(const Duration(milliseconds: 25));
    return List<CartItem>.from(stored);
  }

  @override
  Future<void> saveCart(String tableNumber, List<CartItem> items) async {
    stored = List<CartItem>.from(items);
  }

  @override
  Future<void> clearCart(String tableNumber) async {
    stored = const [];
  }
}

void main() {
  group('CartCubit', () {
    late CartCubit cartCubit;
    late LocalStorageCartRepository cartRepository;

    const classicSpice = SelectedModifier(
      groupId: 'mg-spice',
      groupName: 'Spice Level',
      optionId: 'mo-classic',
      optionName: 'Classic',
      priceDelta: 0,
    );

    const extraSpicy = SelectedModifier(
      groupId: 'mg-spice',
      groupName: 'Spice Level',
      optionId: 'mo-spicy',
      optionName: 'Extra Spicy',
      priceDelta: 0,
    );

    const familyPortion = SelectedModifier(
      groupId: 'mg-portion',
      groupName: 'Portion Size',
      optionId: 'mo-family',
      optionName: 'Family Bowl',
      priceDelta: 180,
    );

    const sampleItem = MenuItem(
      id: 'dish-butter-chicken',
      categoryId: 'c-special',
      name: 'Old Delhi Butter Chicken',
      description: 'Char-grilled tandoori chicken in makhani gravy.',
      price: 495,
      imageUrl: '',
      dietaryTags: [DietaryTag.nonVeg],
      rating: 4.9,
    );

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      cartRepository = LocalStorageCartRepository();
      cartCubit = CartCubit(cartRepository);
    });

    tearDown(() => cartCubit.close());

    test('initial state is empty', () {
      expect(cartCubit.state.items, isEmpty);
      expect(cartCubit.state.totalItemCount, 0);
      expect(cartCubit.state.totalAmount, 0.0);
    });

    test('addItem increments item count and computes total price', () async {
      await cartCubit.addItem(sampleItem);

      expect(cartCubit.state.items.length, 1);
      expect(cartCubit.state.totalItemCount, 1);
      expect(cartCubit.state.totalAmount, sampleItem.price);

      await cartCubit.addItem(sampleItem);
      expect(cartCubit.state.items.length, 1);
      expect(cartCubit.state.totalItemCount, 2);
      expect(cartCubit.state.totalAmount, sampleItem.price * 2);
    });

    test('distinct modifiers or instructions create separate CartItems while canonical matches merge', () async {
      await cartCubit.addItem(
        sampleItem,
        quantity: 1,
        specialInstructions: '  Extra butter  ',
        selectedModifiers: const [classicSpice, familyPortion],
      );

      // Same modifiers in reversed order and whitespace-equivalent note merge.
      await cartCubit.addItem(
        sampleItem,
        quantity: 2,
        specialInstructions: 'Extra butter',
        selectedModifiers: const [familyPortion, classicSpice],
      );

      expect(cartCubit.state.items.length, 1);
      expect(cartCubit.state.items.first.quantity, 3);
      expect(cartCubit.state.items.first.unitPrice, 675);
      expect(cartCubit.state.totalAmount, 675 * 3);

      // Different modifier creates a separate entry.
      await cartCubit.addItem(
        sampleItem,
        quantity: 1,
        specialInstructions: 'Extra butter',
        selectedModifiers: const [extraSpicy, familyPortion],
      );

      // Empty/whitespace note normalizes to null and creates a separate entry.
      await cartCubit.addItem(
        sampleItem,
        quantity: 1,
        specialInstructions: '   ',
        selectedModifiers: const [classicSpice, familyPortion],
      );

      expect(cartCubit.state.items.length, 3);
      expect(cartCubit.state.items.last.specialInstructions, isNull);
      expect(cartCubit.state.totalItemCount, 5);
    });

    test('persists modifier-configured items across bindTable reload', () async {
      await cartCubit.bindTable('8');
      await cartCubit.addItem(
        sampleItem,
        quantity: 2,
        specialInstructions: 'No cilantro',
        selectedModifiers: const [classicSpice, familyPortion],
      );

      final reloadedCubit = CartCubit(LocalStorageCartRepository());
      addTearDown(reloadedCubit.close);
      await reloadedCubit.bindTable('8');

      expect(reloadedCubit.state.items.length, 1);
      final loaded = reloadedCubit.state.items.first;
      expect(loaded.quantity, 2);
      expect(loaded.specialInstructions, 'No cilantro');
      expect(loaded.selectedModifiers, const [classicSpice, familyPortion]);
      expect(loaded.totalPrice, 1350);
    });

    test('updateQuantity modifies quantity and removes when 0', () async {
      await cartCubit.addItem(sampleItem);
      final cartItemId = cartCubit.state.items.first.id;

      await cartCubit.updateQuantity(cartItemId, 5);
      expect(cartCubit.state.totalItemCount, 5);

      await cartCubit.updateQuantity(cartItemId, 0);
      expect(cartCubit.state.items, isEmpty);
    });

    test('clearCart empties all items', () async {
      await cartCubit.addItem(sampleItem);
      expect(cartCubit.state.items.isNotEmpty, true);

      await cartCubit.clearCart();
      expect(cartCubit.state.items, isEmpty);
    });

    test('bindTable merges in-flight addItem mutations instead of overwriting them', () async {
      final delayedRepo = _DelayedCartRepository(
        stored: [
          CartItem(
            id: 'saved-1',
            item: sampleItem,
            quantity: 1,
            selectedModifiers: const [classicSpice],
          ),
        ],
      );
      final racingCubit = CartCubit(delayedRepo);
      addTearDown(racingCubit.close);

      final bindFuture = racingCubit.bindTable('5');
      await racingCubit.addItem(
        sampleItem,
        quantity: 2,
        selectedModifiers: const [classicSpice],
      );
      await racingCubit.addItem(
        sampleItem,
        quantity: 1,
        selectedModifiers: const [extraSpicy],
      );
      await bindFuture;

      expect(racingCubit.state.items.length, 2);
      expect(racingCubit.state.totalItemCount, 4);
      expect(delayedRepo.stored.length, 2);
    });
  });
}
