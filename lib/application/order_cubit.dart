import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/entities/table_order.dart';
import '../../domain/repositories/order_repository.dart';

class OrderState extends Equatable {
  final bool isSubmitting;
  final List<TableOrder> orderHistory;
  final TableOrder? latestOrder;
  final ServiceRequest? lastServiceRequest;
  final bool isSummaryOpen;
  final String? notificationMessage;
  final String? errorMessage;

  const OrderState({
    this.isSubmitting = false,
    this.orderHistory = const [],
    this.latestOrder,
    this.lastServiceRequest,
    this.isSummaryOpen = false,
    this.notificationMessage,
    this.errorMessage,
  });

  OrderState copyWith({
    bool? isSubmitting,
    List<TableOrder>? orderHistory,
    TableOrder? latestOrder,
    ServiceRequest? lastServiceRequest,
    bool? isSummaryOpen,
    String? notificationMessage,
    String? errorMessage,
    bool clearNotification = false,
  }) {
    return OrderState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      orderHistory: orderHistory ?? this.orderHistory,
      latestOrder: latestOrder ?? this.latestOrder,
      lastServiceRequest: lastServiceRequest ?? this.lastServiceRequest,
      isSummaryOpen: isSummaryOpen ?? this.isSummaryOpen,
      notificationMessage: clearNotification ? null : (notificationMessage ?? this.notificationMessage),
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        isSubmitting,
        orderHistory,
        latestOrder,
        lastServiceRequest,
        isSummaryOpen,
        notificationMessage,
        errorMessage,
      ];
}

class OrderCubit extends Cubit<OrderState> {
  final OrderRepository _orderRepository;
  StreamSubscription<List<TableOrder>>? _ordersSubscription;
  String? _boundTableNumber;
  String? _boundTenantId;

  OrderCubit(this._orderRepository) : super(const OrderState());

  void bindSession({required String tableNumber, String? tenantId}) {
    if (_boundTableNumber == tableNumber &&
        _boundTenantId == tenantId &&
        _ordersSubscription != null) {
      return;
    }

    _ordersSubscription?.cancel();
    _boundTableNumber = tableNumber;
    _boundTenantId = tenantId;

    loadOrderHistory(tableNumber, tenantId: tenantId);

    final stream = _orderRepository.watchOrders(
      tableNumber: tableNumber,
      tenantId: tenantId,
    );

    _ordersSubscription = stream.listen((orders) {
      TableOrder? updatedLatest;
      if (state.latestOrder != null) {
        final match =
            orders.where((o) => o.id == state.latestOrder!.id).firstOrNull;
        updatedLatest = match ?? (orders.isNotEmpty ? orders.last : null);
      } else if (orders.isNotEmpty) {
        updatedLatest = orders.last;
      }

      emit(state.copyWith(
        orderHistory: orders,
        latestOrder: updatedLatest,
      ));
    });
  }

  Future<TableOrder?> submitOrder({
    required String tableNumber,
    required List<CartItem> items,
    String? tenantId,
  }) async {
    if (items.isEmpty) return null;

    emit(state.copyWith(isSubmitting: true, errorMessage: null));
    try {
      final roundNumber = state.orderHistory.length + 1;
      final effectiveTenant = tenantId ?? _boundTenantId;
      final order = await _orderRepository.placeOrder(
        tableNumber: tableNumber,
        items: items,
        roundNumber: roundNumber,
        tenantId: effectiveTenant,
      );

      final updatedHistory = List<TableOrder>.from(state.orderHistory);
      final index = updatedHistory.indexWhere((o) => o.id == order.id);
      if (index != -1) {
        updatedHistory[index] = order;
      } else {
        updatedHistory.add(order);
      }

      emit(state.copyWith(
        isSubmitting: false,
        latestOrder: order,
        orderHistory: updatedHistory,
        isSummaryOpen: true,
        notificationMessage: 'Order sent to kitchen for Table $tableNumber!',
      ));

      return order;
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to dispatch order: ${e.toString()}',
      ));
      return null;
    }
  }

  Future<void> loadOrderHistory(String tableNumber, {String? tenantId}) async {
    try {
      final effectiveTenant = tenantId ?? _boundTenantId;
      final history = await _orderRepository.getOrderHistory(
        tableNumber,
        tenantId: effectiveTenant,
      );
      TableOrder? updatedLatest = state.latestOrder;
      if (updatedLatest != null) {
        final match =
            history.where((o) => o.id == updatedLatest!.id).firstOrNull;
        if (match != null) updatedLatest = match;
      } else if (history.isNotEmpty) {
        updatedLatest = history.last;
      }
      emit(state.copyWith(
        orderHistory: history,
        latestOrder: updatedLatest,
      ));
    } catch (_) {}
  }

  Future<void> callWaiter(
    String tableNumber, {
    String? tenantId,
    String? reason,
  }) async {
    try {
      final req = await _orderRepository.sendServiceRequest(
        tableNumber: tableNumber,
        type: ServiceRequestType.callWaiter,
        tenantId: tenantId ?? _boundTenantId,
        reason: reason,
      );
      final reasonSuffix =
          (reason != null && reason.trim().isNotEmpty) ? ' ($reason)' : '';
      emit(state.copyWith(
        lastServiceRequest: req,
        notificationMessage:
            'Waiter notified for Table $tableNumber$reasonSuffix. Someone will be with you shortly.',
      ));
    } catch (_) {}
  }

  Future<void> requestCheck(String tableNumber, {String? tenantId}) async {
    try {
      final req = await _orderRepository.sendServiceRequest(
        tableNumber: tableNumber,
        type: ServiceRequestType.requestCheck,
        tenantId: tenantId ?? _boundTenantId,
      );
      emit(state.copyWith(
        lastServiceRequest: req,
        notificationMessage:
            'Bill request sent for Table $tableNumber. Staff will bring your receipt.',
      ));
    } catch (_) {}
  }

  void openSummaryModal() {
    emit(state.copyWith(isSummaryOpen: true));
  }

  void closeSummaryModal() {
    emit(state.copyWith(isSummaryOpen: false));
  }

  void dismissNotification() {
    emit(state.copyWith(clearNotification: true));
  }

  @override
  Future<void> close() {
    _ordersSubscription?.cancel();
    return super.close();
  }
}

