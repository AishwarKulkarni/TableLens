import 'dish.dart';

/// Single item within a customer cart draft before submission.
class OrderDraftItem {
  final Dish dish;
  final int quantity;
  final String? specialRequest;

  const OrderDraftItem({
    required this.dish,
    this.quantity = 1,
    this.specialRequest,
  });

  OrderDraftItem copyWith({
    Dish? dish,
    int? quantity,
    String? specialRequest,
  }) {
    return OrderDraftItem(
      dish: dish ?? this.dish,
      quantity: quantity ?? this.quantity,
      specialRequest: specialRequest ?? this.specialRequest,
    );
  }
}

/// In-session customer cart draft prepared for submission.
class OrderDraft {
  final String venueId;
  final int tableNumber;
  final String? tableId;
  final List<OrderDraftItem> items;

  const OrderDraft({
    required this.venueId,
    required this.tableNumber,
    this.tableId,
    required this.items,
  });
}

/// Result of submitting an order.
class OrderSubmissionResult {
  final String orderId;
  final dynamic order;

  const OrderSubmissionResult({
    required this.orderId,
    required this.order,
  });
}

