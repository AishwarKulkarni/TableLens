import 'dart:async';
import '../dtos/order_dto.dart';
import '../dtos/service_request_dto.dart';
import 'order_remote_data_source.dart';

class MockOrderRemoteDataSource implements OrderRemoteDataSource {
  final Map<String, List<OrderDto>> _ordersByTenantTable = {};
  final List<ServiceRequestDto> _serviceRequests = [];
  final Map<String, StreamController<List<OrderDto>>> _orderControllers = {};
  final Duration latency;
  final Duration preparationDelay;
  final Duration servedDelay;
  final Set<Timer> _activeTimers = {};
  bool _isDisposed = false;

  MockOrderRemoteDataSource({
    this.latency = const Duration(milliseconds: 100),
    this.preparationDelay = const Duration(seconds: 5),
    this.servedDelay = const Duration(seconds: 10),
  });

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

    _scheduleProgression(key, orderId);

    return order;
  }

  void _scheduleProgression(String key, String orderId) {
    if (_isDisposed) return;

    Timer? prepTimer;
    Timer? servedTimer;
    prepTimer = Timer(preparationDelay, () {
      if (prepTimer != null) _activeTimers.remove(prepTimer);
      if (_isDisposed) return;
      _updateOrderStatus(key, orderId, 'inPreparation');

      servedTimer = Timer(servedDelay, () {
        if (servedTimer != null) _activeTimers.remove(servedTimer);
        if (_isDisposed) return;
        _updateOrderStatus(key, orderId, 'served');
      });
      if (servedTimer != null) _activeTimers.add(servedTimer!);
    });
    _activeTimers.add(prepTimer);
  }

  void _updateOrderStatus(String key, String orderId, String newStatus) {
    final currentOrders = _ordersByTenantTable[key];
    if (currentOrders == null) return;
    final index = currentOrders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;

    currentOrders[index] = currentOrders[index].copyWith(status: newStatus);
    final controller = _orderControllers[key];
    if (controller != null && !controller.isClosed) {
      controller.add(List.unmodifiable(currentOrders));
    }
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
    String? reason,
  }) async {
    if (latency > Duration.zero) {
      await Future.delayed(latency);
    }
    final request = ServiceRequestDto(
      id: 'req-${DateTime.now().millisecondsSinceEpoch}',
      tenantId: tenantId,
      tableNumber: tableNumber,
      type: type,
      reason: reason,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    _serviceRequests.add(request);
    return request;
  }

  void dispose() {
    _isDisposed = true;
    for (final timer in _activeTimers) {
      timer.cancel();
    }
    _activeTimers.clear();
    for (final controller in _orderControllers.values) {
      controller.close();
    }
    _orderControllers.clear();
  }
}
