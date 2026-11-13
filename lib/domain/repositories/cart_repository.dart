import '../entities/cart_item.dart';

abstract class CartRepository {
  Future<List<CartItem>> loadCart(String tableNumber);
  Future<void> saveCart(String tableNumber, List<CartItem> items);
  Future<void> clearCart(String tableNumber);
}

