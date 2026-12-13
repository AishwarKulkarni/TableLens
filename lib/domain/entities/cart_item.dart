import 'package:equatable/equatable.dart';

import 'dish_modifier.dart';
import 'menu_item.dart';

class CartItem extends Equatable {
  final String id;
  final MenuItem item;
  final int quantity;
  final String? specialInstructions;
  final List<SelectedModifier> selectedModifiers;

  const CartItem({
    required this.id,
    required this.item,
    required this.quantity,
    this.specialInstructions,
    this.selectedModifiers = const [],
  });

  double get modifiersPriceDelta =>
      selectedModifiers.fold<double>(0.0, (sum, m) => sum + m.priceDelta);

  double get unitPrice => item.price + modifiersPriceDelta;

  double get totalPrice => unitPrice * quantity;

  CartItem copyWith({
    int? quantity,
    String? specialInstructions,
    List<SelectedModifier>? selectedModifiers,
  }) {
    return CartItem(
      id: id,
      item: item,
      quantity: quantity ?? this.quantity,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      selectedModifiers: selectedModifiers ?? this.selectedModifiers,
    );
  }

  @override
  List<Object?> get props => [
        id,
        item,
        quantity,
        specialInstructions,
        selectedModifiers,
      ];
}
