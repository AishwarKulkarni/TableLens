import 'package:equatable/equatable.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/menu_item.dart';

class OrderItemDto extends Equatable {
  final String id;
  final String? orderId;
  final String? menuItemId;
  final String itemName;
  final double unitPrice;
  final int quantity;
  final String? specialInstructions;
  final DateTime? createdAt;

  const OrderItemDto({
    required this.id,
    this.orderId,
    this.menuItemId,
    required this.itemName,
    required this.unitPrice,
    this.quantity = 1,
    this.specialInstructions,
    this.createdAt,
  });

  OrderItemDto copyWith({
    String? id,
    String? orderId,
    String? menuItemId,
    String? itemName,
    double? unitPrice,
    int? quantity,
    String? specialInstructions,
    DateTime? createdAt,
  }) {
    return OrderItemDto(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      menuItemId: menuItemId ?? this.menuItemId,
      itemName: itemName ?? this.itemName,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory OrderItemDto.fromJson(Map<String, dynamic> json) {
    return OrderItemDto(
      id: json['id'] as String,
      orderId: json['order_id'] as String?,
      menuItemId: json['menu_item_id'] as String?,
      itemName: json['item_name'] as String,
      unitPrice: (json['unit_price'] as num).toDouble(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      specialInstructions: json['special_instructions'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  factory OrderItemDto.fromDomain(
    CartItem cartItem, {
    String? orderId,
    DateTime? createdAt,
  }) {
    return OrderItemDto(
      id: cartItem.id,
      orderId: orderId,
      menuItemId: cartItem.item.id,
      itemName: cartItem.item.name,
      unitPrice: cartItem.item.price,
      quantity: cartItem.quantity,
      specialInstructions: cartItem.specialInstructions,
      createdAt: createdAt,
    );
  }

  CartItem toDomain({MenuItem? menuItem}) {
    return CartItem(
      id: id,
      item: menuItem ??
          MenuItem(
            id: menuItemId ?? id,
            categoryId: '',
            name: itemName,
            description: '',
            price: unitPrice,
            imageUrl: '',
          ),
      quantity: quantity,
      specialInstructions: specialInstructions,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'order_id': orderId,
      'menu_item_id': menuItemId,
      'item_name': itemName,
      'unit_price': unitPrice,
      'quantity': quantity,
      'special_instructions': specialInstructions,
    };
    if (createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }
    return map;
  }

  @override
  List<Object?> get props => [
        id,
        orderId,
        menuItemId,
        itemName,
        unitPrice,
        quantity,
        specialInstructions,
        createdAt,
      ];
}
