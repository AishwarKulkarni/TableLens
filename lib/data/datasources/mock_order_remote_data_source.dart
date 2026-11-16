import 'dart:async';
import '../dtos/order_dto.dart';
import '../dtos/service_request_dto.dart';
import 'order_remote_data_source.dart';

class MockOrderRemoteDataSource implements OrderRemoteDataSource {
  final Map<String, List<OrderDto>> _ordersByTenantTable = {};
  final List<ServiceRequestDto> _serviceRequests = [];
  final Map<String, StreamController<List<OrderDto>>> _orderControllers = {};
  final Duration latency;

  MockOrderRemoteDataSource({this.latency = const Duration(milliseconds: 100)});

  String _key(String tenantId, String tableNumber) => '$tenantId::$tableNumber';

  StreamController<List<OrderDto>> _getOrCreateController(String key) {
    return _orderControllers.putIfAbsent(
      key,
      () => StreamController<List<OrderDto>>.broadcast(),
    );
  }

  @override
  Future<OrderDto> placeOrder({
    required String tenantId,
    required String tableNumber,
    required List<OrderItemDto> items,
    required double totalAmount,
    required int roundNumber,
  }) async {
    if (latency > Duration.zero) {
      await Future.delayed(latency);
    }
    final key = _key(tenantId, tableNumber);
    final orderId = 'ord-${DateTime.now().millisecondsSinceEpoch}';
    final order = OrderDto(
      id: orderId,
      tenantId: tenantId,
      tableNumber: tableNumber,
      totalAmount: totalAmount,
      roundNumber: roundNumber,
      status: 'dispatched',
      createdAt: DateTime.now(),
      items: items.map((i) => i.copyWith(orderId: orderId)).toList(),
    );

    final currentOrders = _ordersByTenantTable[key] ?? [];
    currentOrders.add(order);
    _ordersByTenantTable[key] = currentOrders;

    final controller = _getOrCreateController(key);
    controller.add(List.unmodifiable(currentOrders));

    return order;
  }

  @override
  Future<List<OrderDto>> getOrderHistory({
    required String tenantId,
    required String tableNumber,
  }) async {
    if (latency > Duration.zero) {
      await Future.delayed(latency);
    }
    final key = _key(tenantId, tableNumber);
    return List.from(_ordersByTenantTable[key] ?? []);
  }

  @override
  Stream<List<OrderDto>> watchOrders({
    required String tenantId,
    required String tableNumber,
  }) {
    final key = _key(tenantId, tableNumber);
    final controller = _getOrCreateController(key);
    return controller.stream;
  }

  @override
  Future<ServiceRequestDto> sendServiceRequest({
    required String tenantId,
    required String tableNumber,
    required String type,
  }) async {
    if (latency > Duration.zero) {
      await Future.delayed(latency);
    }
    final request = ServiceRequestDto(
      id: 'req-${DateTime.now().millisecondsSinceEpoch}',
      tenantId: tenantId,
      tableNumber: tableNumber,
      type: type,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    _serviceRequests.add(request);
    return request;
  }

  void dispose() {
    for (final controller in _orderControllers.values) {
      controller.close();
    }
    _orderControllers.clear();
  }
}
