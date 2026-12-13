import '../entities/service_request.dart';
import '../entities/table_order.dart';

abstract class StaffConsoleRepository {
  Stream<List<TableOrder>> watchActiveOrders({required String tenantId});

  Stream<List<ServiceRequest>> watchActiveServiceRequests({
    required String tenantId,
  });

  Future<TableOrder> advanceOrderStatus({
    required String orderId,
    required OrderStatus nextStatus,
  });

  Future<ServiceRequest> triageServiceRequest({
    required String requestId,
    required ServiceRequestStatus nextStatus,
  });

  Future<int> settleTable({
    required String tenantId,
    required String tableNumber,
    String? billRequestId,
  });
}
