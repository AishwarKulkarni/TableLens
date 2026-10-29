enum OrderStatus {
  pending,
  done,
}

/// Frozen snapshot of a single item in a submitted order.
class OrderItemSnapshot {
  final String id;
  final String orderId;
  final String dishId;
  final String dishNameSnapshot;
  final int dishPriceSnapshot;
  final int quantity;
  final String? specialRequest;

  const OrderItemSnapshot({
    required this.id,
    required this.orderId,
    required this.dishId,
    required this.dishNameSnapshot,
    required this.dishPriceSnapshot,
    required this.quantity,
    this.specialRequest,
  });
}

/// Submitted customer order with frozen line items.
class Order {
  final String id;
  final String venueId;
  final int tableNumber;
  final String? tableId;
  final OrderStatus status;
  final DateTime submittedAt;
  final DateTime? completedAt;
  final List<OrderItemSnapshot> items;

  const Order({
    required this.id,
    required this.venueId,
    required this.tableNumber,
    this.tableId,
    required this.status,
    required this.submittedAt,
    this.completedAt,
    required this.items,
  });

  int get totalPaise {
    return items.fold(0, (sum, item) => sum + (item.dishPriceSnapshot * item.quantity));
  }

  Order copyWith({
    String? id,
    String? venueId,
    int? tableNumber,
    String? tableId,
    OrderStatus? status,
    DateTime? submittedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    List<OrderItemSnapshot>? items,
  }) {
    return Order(
      id: id ?? this.id,
      venueId: venueId ?? this.venueId,
      tableNumber: tableNumber ?? this.tableNumber,
      tableId: tableId ?? this.tableId,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      items: items ?? this.items,
    );
  }
}

