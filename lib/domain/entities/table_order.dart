import 'package:equatable/equatable.dart';
import 'cart_item.dart';

enum OrderStatus { dispatched, inPreparation, served }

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

