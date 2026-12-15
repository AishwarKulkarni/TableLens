import '../dtos/order_dto.dart';
import '../dtos/service_request_dto.dart';
import '../dtos/staff_user_dto.dart';

abstract class StaffRemoteDataSource {
  Future<StaffUserDto?> restoreSession({String? tenantId});

  Future<StaffUserDto> signIn({
    required String email,
    required String password,
    String? tenantId,
  });

  Future<void> signUp({required String email, required String password});

  Future<void> signOut();

  Stream<List<OrderDto>> watchActiveOrders({required String tenantId});

  Stream<List<ServiceRequestDto>> watchActiveServiceRequests({
    required String tenantId,
  });

  Future<OrderDto> advanceOrderStatus({
    required String orderId,
    required String nextStatus,
  });

  Future<ServiceRequestDto> triageServiceRequest({
    required String requestId,
    required String nextStatus,
  });

  Future<int> settleTable({
    required String tenantId,
    required String tableNumber,
    String? billRequestId,
  });
}
