import '../dtos/order_dto.dart';
import '../dtos/service_request_dto.dart';
import 'order_remote_data_source.dart';

class SupabaseOrderRemoteDataSource implements OrderRemoteDataSource {
  @override
  Future<OrderDto> placeOrder({
    required String tenantId,
    required String tableNumber,
    required List<OrderItemDto> items,
    required double totalAmount,
    required int roundNumber,
  }) async {
    throw UnimplementedError(
      'Live Supabase backend is not configured. Run with USE_MOCK_DATA=true.',
    );
  }

  @override
  Future<List<OrderDto>> getOrderHistory({
    required String tenantId,
    required String tableNumber,
  }) async {
    throw UnimplementedError(
      'Live Supabase backend is not configured. Run with USE_MOCK_DATA=true.',
    );
  }

  @override
  Stream<List<OrderDto>> watchOrders({
    required String tenantId,
    required String tableNumber,
  }) {
    throw UnimplementedError(
      'Live Supabase backend is not configured. Run with USE_MOCK_DATA=true.',
    );
  }

  @override
  Future<ServiceRequestDto> sendServiceRequest({
    required String tenantId,
    required String tableNumber,
    required String type,
    String? reason,
  }) async {
    throw UnimplementedError(
      'Live Supabase backend is not configured. Run with USE_MOCK_DATA=true.',
    );
  }
}
