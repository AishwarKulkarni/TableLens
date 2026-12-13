import '../../core/config/app_config.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/entities/table_order.dart';
import '../../domain/repositories/staff_console_repository.dart';
import '../datasources/staff_remote_data_source.dart';
import '../datasources/supabase_staff_remote_data_source.dart';

class SupabaseStaffConsoleRepository implements StaffConsoleRepository {
  final StaffRemoteDataSource _remoteDataSource;

  SupabaseStaffConsoleRepository({StaffRemoteDataSource? remoteDataSource})
      : _remoteDataSource =
            remoteDataSource ?? SupabaseStaffRemoteDataSource();

  String _resolveTenantId(String tenantId) =>
      tenantId.isNotEmpty ? tenantId : AppConfig.defaultTenantId;

  String _orderStatusToDb(OrderStatus status) {
    if (status == OrderStatus.inPreparation) {
      return 'in_preparation';
    }
    return status.name;
  }

  @override
  Stream<List<TableOrder>> watchActiveOrders({required String tenantId}) {
    return _remoteDataSource
        .watchActiveOrders(tenantId: _resolveTenantId(tenantId))
        .map((dtos) => dtos.map((d) => d.toDomain()).toList());
  }

  @override
  Stream<List<ServiceRequest>> watchActiveServiceRequests({
    required String tenantId,
  }) {
    return _remoteDataSource
        .watchActiveServiceRequests(tenantId: _resolveTenantId(tenantId))
        .map((dtos) => dtos.map((d) => d.toDomain()).toList());
  }

  @override
  Future<TableOrder> advanceOrderStatus({
    required String orderId,
    required OrderStatus nextStatus,
  }) async {
    final dto = await _remoteDataSource.advanceOrderStatus(
      orderId: orderId,
      nextStatus: _orderStatusToDb(nextStatus),
    );
    return dto.toDomain();
  }

  @override
  Future<ServiceRequest> triageServiceRequest({
    required String requestId,
    required ServiceRequestStatus nextStatus,
  }) async {
    final dto = await _remoteDataSource.triageServiceRequest(
      requestId: requestId,
      nextStatus: nextStatus.name,
    );
    return dto.toDomain();
  }

  @override
  Future<int> settleTable({
    required String tenantId,
    required String tableNumber,
    String? billRequestId,
  }) {
    return _remoteDataSource.settleTable(
      tenantId: _resolveTenantId(tenantId),
      tableNumber: tableNumber,
      billRequestId: billRequestId,
    );
  }
}
