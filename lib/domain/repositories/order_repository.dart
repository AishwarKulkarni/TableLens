import '../entities/cart_item.dart';
import '../entities/service_request.dart';
import '../entities/table_order.dart';

abstract class OrderRepository {
  Future<TableOrder> placeOrder({
    required String tableNumber,
    required List<CartItem> items,
    required int roundNumber,
    String? tenantId,
  });

  Future<List<TableOrder>> getOrderHistory(
    String tableNumber, {
    String? tenantId,
  });

  Future<ServiceRequest> sendServiceRequest({
    required String tableNumber,
    required ServiceRequestType type,
    String? tenantId,
    String? reason,
  });

  Future<List<ServiceRequest>> getServiceRequests(
    String tableNumber, {
    String? tenantId,
  });

  Stream<List<TableOrder>> watchOrders({
    required String tableNumber,
    String? tenantId,
  });

  Stream<List<ServiceRequest>> watchServiceRequests({
    required String tableNumber,
    String? tenantId,
  });

  Future<void> cancelServiceRequest({required String requestId});
}
