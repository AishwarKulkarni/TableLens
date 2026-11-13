import '../entities/cart_item.dart';
import '../entities/service_request.dart';
import '../entities/table_order.dart';

abstract class OrderRepository {
  Future<TableOrder> placeOrder({
    required String tableNumber,
    required List<CartItem> items,
    required int roundNumber,
  });
  Future<List<TableOrder>> getOrderHistory(String tableNumber);
  Future<ServiceRequest> sendServiceRequest({
    required String tableNumber,
    required ServiceRequestType type,
  });
}

