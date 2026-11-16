import '../../core/config/app_config.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/entities/table_order.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/mock_order_remote_data_source.dart';
import '../datasources/order_remote_data_source.dart';
import '../datasources/supabase_order_remote_data_source.dart';
import '../dtos/order_item_dto.dart';

class MockOrderRepository implements OrderRepository {
  final OrderRemoteDataSource _remoteDataSource;

  MockOrderRepository({OrderRemoteDataSource? remoteDataSource})
      : _remoteDataSource = remoteDataSource ??
            (AppConfig.useMockData
                ? MockOrderRemoteDataSource()
                : SupabaseOrderRemoteDataSource());

  @override
  Future<TableOrder> placeOrder({
    required String tableNumber,
    required List<CartItem> items,
    required int roundNumber,
    String? tenantId,
  }) async {
    final effectiveTenant = (tenantId != null && tenantId.isNotEmpty)
        ? tenantId
        : AppConfig.defaultTenantId;
    final totalAmount =
        items.fold<double>(0.0, (sum, item) => sum + item.totalPrice);
    final orderItemDtos = items.map((i) => OrderItemDto.fromDomain(i)).toList();

    final orderDto = await _remoteDataSource.placeOrder(
      tenantId: effectiveTenant,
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
    final effectiveTenant = (tenantId != null && tenantId.isNotEmpty)
        ? tenantId
        : AppConfig.defaultTenantId;
    final dtos = await _remoteDataSource.getOrderHistory(
      tenantId: effectiveTenant,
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
    final effectiveTenant = (tenantId != null && tenantId.isNotEmpty)
        ? tenantId
        : AppConfig.defaultTenantId;
    final dto = await _remoteDataSource.sendServiceRequest(
      tenantId: effectiveTenant,
      tableNumber: tableNumber,
      type: type.name,
      reason: reason,
    );
    return dto.toDomain();
  }

  @override
  Stream<List<TableOrder>> watchOrders({
    required String tableNumber,
    String? tenantId,
  }) {
    final effectiveTenant = (tenantId != null && tenantId.isNotEmpty)
        ? tenantId
        : AppConfig.defaultTenantId;
    return _remoteDataSource
        .watchOrders(tenantId: effectiveTenant, tableNumber: tableNumber)
        .map((dtos) => dtos.map((d) => d.toDomain()).toList());
  }
}
