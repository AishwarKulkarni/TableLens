import 'package:equatable/equatable.dart';
import 'cart_item.dart';

enum OrderStatus { dispatched, inPreparation, served, paid }

class TableOrder extends Equatable {
  final String id;
  final String tableNumber;
  final List<CartItem> items;
  final double totalAmount;
  final DateTime timestamp;
  final OrderStatus status;
  final int roundNumber;

  const TableOrder({
    required this.id,
    required this.tableNumber,
    required this.items,
    required this.totalAmount,
    required this.timestamp,
    this.status = OrderStatus.dispatched,
    this.roundNumber = 1,
  });

  TableOrder copyWith({
    String? id,
    String? tableNumber,
    List<CartItem>? items,
    double? totalAmount,
    DateTime? timestamp,
    OrderStatus? status,
    int? roundNumber,
  }) {
    return TableOrder(
      id: id ?? this.id,
      tableNumber: tableNumber ?? this.tableNumber,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      roundNumber: roundNumber ?? this.roundNumber,
    );
  }

  @override
  List<Object?> get props => [
        id,
        tableNumber,
        items,
        totalAmount,
        timestamp,
        status,
        roundNumber,
      ];
}

