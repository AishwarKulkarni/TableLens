import '../../domain/entities/cart_item.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/entities/table_order.dart';
import '../../domain/repositories/order_repository.dart';

class MockOrderRepository implements OrderRepository {
  final Map<String, List<TableOrder>> _ordersByTable = {};
  final List<ServiceRequest> _serviceRequests = [];

  @override
  Future<TableOrder> placeOrder({
    required String tableNumber,
    required List<CartItem> items,
    required int roundNumber,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));

    final totalAmount = items.fold<double>(0.0, (sum, item) => sum + item.totalPrice);
    final order = TableOrder(
      id: 'ord-${DateTime.now().millisecondsSinceEpoch}',
      tableNumber: tableNumber,
      items: List.from(items),
      totalAmount: totalAmount,
      timestamp: DateTime.now(),
      status: OrderStatus.dispatched,
      roundNumber: roundNumber,
    );

    final currentOrders = _ordersByTable[tableNumber] ?? [];
    currentOrders.add(order);
    _ordersByTable[tableNumber] = currentOrders;

    return order;
  }

  @override
  Future<List<TableOrder>> getOrderHistory(String tableNumber) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return List.from(_ordersByTable[tableNumber] ?? []);
  }

  @override
  Future<ServiceRequest> sendServiceRequest({
    required String tableNumber,
    required ServiceRequestType type,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final request = ServiceRequest(
      id: 'req-${DateTime.now().millisecondsSinceEpoch}',
      tableNumber: tableNumber,
      type: type,
      requestedAt: DateTime.now(),
    );
    _serviceRequests.add(request);
    return request;
  }
}

