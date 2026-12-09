import '../dtos/order_dto.dart';
import '../dtos/service_request_dto.dart';

abstract class OrderRemoteDataSource {
  Future<OrderDto> placeOrder({
    required String tenantId,
    required String tableNumber,
    required List<OrderItemDto> items,
    required double totalAmount,
    required int roundNumber,
  });

  Future<List<OrderDto>> getOrderHistory({
    required String tenantId,
    required String tableNumber,
  });

  Stream<List<OrderDto>> watchOrders({
    required String tenantId,
    required String tableNumber,
  });

  Future<ServiceRequestDto> sendServiceRequest({
    required String tenantId,
    required String tableNumber,
    required String type,
    String? reason,
  });

  Future<List<ServiceRequestDto>> getServiceRequests({
    required String tenantId,
    required String tableNumber,
  });

  Stream<List<ServiceRequestDto>> watchServiceRequests({
    required String tenantId,
    required String tableNumber,
  });

  Future<void> cancelServiceRequest({required String requestId});
}
