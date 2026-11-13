import 'package:table_lens/application/cart_cubit.dart';
import 'package:table_lens/data/fixtures/kitchen14_fixture.dart';
import 'package:table_lens/data/repositories/local_storage_cart_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CartCubit', () {
    late CartCubit cartCubit;
    late LocalStorageCartRepository cartRepository;

    setUp(() {
      cartRepository = LocalStorageCartRepository();
      cartCubit = CartCubit(cartRepository);
    });

    test('initial state is empty', () {
      expect(cartCubit.state.items, isEmpty);
      expect(cartCubit.state.totalItemCount, 0);
      expect(cartCubit.state.totalAmount, 0.0);
    });

    test('addItem increments item count and computes total price', () async {
      final sampleItem = Kitchen14Fixture.menuItems.first;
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
      final sampleItem = Kitchen14Fixture.menuItems.first;
      await cartCubit.addItem(sampleItem);
      final cartItemId = cartCubit.state.items.first.id;

      await cartCubit.updateQuantity(cartItemId, 5);
      expect(cartCubit.state.totalItemCount, 5);

      await cartCubit.updateQuantity(cartItemId, 0);
      expect(cartCubit.state.items, isEmpty);
    });

    test('clearCart empties all items', () async {
      final sampleItem = Kitchen14Fixture.menuItems.first;
      await cartCubit.addItem(sampleItem);
      expect(cartCubit.state.items.isNotEmpty, true);

      await cartCubit.clearCart();
      expect(cartCubit.state.items, isEmpty);
    });
  });
}

