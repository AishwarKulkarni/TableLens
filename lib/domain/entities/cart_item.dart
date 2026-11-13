import 'package:equatable/equatable.dart';
import 'menu_item.dart';

class CartItem extends Equatable {
  final String id;
  final MenuItem item;
  final int quantity;
  final String? specialInstructions;

  const CartItem({
    required this.id,
    required this.item,
    required this.quantity,
    this.specialInstructions,
  });

  double get totalPrice => item.price * quantity;

  CartItem copyWith({
    int? quantity,
    String? specialInstructions,
  }) {
    return CartItem(
      id: id,
      item: item,
      quantity: quantity ?? this.quantity,
      specialInstructions: specialInstructions ?? this.specialInstructions,
    );
  }

  @override
  List<Object?> get props => [id, item, quantity, specialInstructions];
}

