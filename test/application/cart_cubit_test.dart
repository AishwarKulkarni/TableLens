import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/cart_cubit.dart';
import 'package:table_lens/data/repositories/local_storage_cart_repository.dart';
import 'package:table_lens/domain/entities/menu_item.dart';

void main() {
  group('CartCubit', () {
    late CartCubit cartCubit;
    late LocalStorageCartRepository cartRepository;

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
  });
}
