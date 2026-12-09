import '../../core/config/app_config.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/entities/table_order.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/order_remote_data_source.dart';
import '../datasources/supabase_order_remote_data_source.dart';
import '../dtos/order_item_dto.dart';

class SupabaseOrderRepository implements OrderRepository {
  final OrderRemoteDataSource _remoteDataSource;

  SupabaseOrderRepository({OrderRemoteDataSource? remoteDataSource})
      : _remoteDataSource =
            remoteDataSource ?? SupabaseOrderRemoteDataSource();

  String _resolveTenantId(String? tenantId) =>
      (tenantId != null && tenantId.isNotEmpty)
          ? tenantId
          : AppConfig.defaultTenantId;

  @override
  Future<TableOrder> placeOrder({
    required String tableNumber,
    required List<CartItem> items,
    required int roundNumber,
    String? tenantId,
  }) async {
    final totalAmount =
        items.fold<double>(0.0, (sum, item) => sum + item.totalPrice);
    final orderItemDtos = items.map((i) => OrderItemDto.fromDomain(i)).toList();

    final orderDto = await _remoteDataSource.placeOrder(
      tenantId: _resolveTenantId(tenantId),
      tableNumber: tableNumber,
      items: orderItemDtos,
      totalAmount: totalAmount,
      roundNumber: roundNumber,
    );
    return orderDto.toDomain();
  }

  @override
  Future<List<TableOrder>> getOrderHistory(
    String tableNumber, {
    String? tenantId,
  }) async {
    final dtos = await _remoteDataSource.getOrderHistory(
      tenantId: _resolveTenantId(tenantId),
      tableNumber: tableNumber,
    );
    return dtos.map((dto) => dto.toDomain()).toList();
  }

  @override
  Future<ServiceRequest> sendServiceRequest({
    required String tableNumber,
    required ServiceRequestType type,
    String? tenantId,
    String? reason,
  }) async {
    final dto = await _remoteDataSource.sendServiceRequest(
      tenantId: _resolveTenantId(tenantId),
      tableNumber: tableNumber,
      type: type.name,
      reason: reason,
    );
    return dto.toDomain();
  }

  @override
  Future<List<ServiceRequest>> getServiceRequests(
    String tableNumber, {
    String? tenantId,
  }) async {
    final dtos = await _remoteDataSource.getServiceRequests(
      tenantId: _resolveTenantId(tenantId),
      tableNumber: tableNumber,
    );
    return dtos.map((dto) => dto.toDomain()).toList();
  }

  @override
  Stream<List<TableOrder>> watchOrders({
    required String tableNumber,
    String? tenantId,
  }) {
    return _remoteDataSource
        .watchOrders(
          tenantId: _resolveTenantId(tenantId),
          tableNumber: tableNumber,
        )
        .map((dtos) => dtos.map((d) => d.toDomain()).toList());
  }

  @override
  Stream<List<ServiceRequest>> watchServiceRequests({
    required String tableNumber,
    String? tenantId,
  }) {
    return _remoteDataSource
        .watchServiceRequests(
          tenantId: _resolveTenantId(tenantId),
          tableNumber: tableNumber,
        )
        .map((dtos) => dtos.map((d) => d.toDomain()).toList());
  }

  @override
  Future<void> cancelServiceRequest({required String requestId}) {
    return _remoteDataSource.cancelServiceRequest(requestId: requestId);
  }
}
