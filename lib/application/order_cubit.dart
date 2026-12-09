import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/entities/table_order.dart';
import '../../domain/repositories/order_repository.dart';

class OrderState extends Equatable {
  final bool isSubmitting;
  final bool isSendingServiceRequest;
  final List<TableOrder> orderHistory;
  final TableOrder? latestOrder;
  final ServiceRequest? lastServiceRequest;
  final List<ServiceRequest> activeServiceRequests;
  final bool isSummaryOpen;
  final String? notificationMessage;
  final String? errorMessage;

  const OrderState({
    this.isSubmitting = false,
    this.isSendingServiceRequest = false,
    this.orderHistory = const [],
    this.latestOrder,
    this.lastServiceRequest,
    this.activeServiceRequests = const [],
    this.isSummaryOpen = false,
    this.notificationMessage,
    this.errorMessage,
  });

  OrderState copyWith({
    bool? isSubmitting,
    bool? isSendingServiceRequest,
    List<TableOrder>? orderHistory,
    TableOrder? latestOrder,
    bool clearLatestOrder = false,
    ServiceRequest? lastServiceRequest,
    List<ServiceRequest>? activeServiceRequests,
    bool? isSummaryOpen,
    String? notificationMessage,
    String? errorMessage,
    bool clearNotification = false,
    bool clearError = false,
  }) {
    return OrderState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSendingServiceRequest:
          isSendingServiceRequest ?? this.isSendingServiceRequest,
      orderHistory: orderHistory ?? this.orderHistory,
      latestOrder:
          clearLatestOrder ? null : (latestOrder ?? this.latestOrder),
      lastServiceRequest: lastServiceRequest ?? this.lastServiceRequest,
      activeServiceRequests:
          activeServiceRequests ?? this.activeServiceRequests,
      isSummaryOpen: isSummaryOpen ?? this.isSummaryOpen,
      notificationMessage: clearNotification
          ? null
          : (notificationMessage ?? this.notificationMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        isSubmitting,
        isSendingServiceRequest,
        orderHistory,
        latestOrder,
        lastServiceRequest,
        activeServiceRequests,
        isSummaryOpen,
        notificationMessage,
        errorMessage,
      ];
}

class OrderCubit extends Cubit<OrderState> {
  final OrderRepository _orderRepository;
  StreamSubscription<List<TableOrder>>? _ordersSubscription;
  StreamSubscription<List<ServiceRequest>>? _serviceRequestsSubscription;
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
    _serviceRequestsSubscription?.cancel();
    _boundTableNumber = tableNumber;
    _boundTenantId = tenantId;

    final ordersStream = _orderRepository.watchOrders(
      tableNumber: tableNumber,
      tenantId: tenantId,
    );

    _ordersSubscription = ordersStream.listen(
      (orders) {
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
          clearLatestOrder: updatedLatest == null,
        ));
      },
      onError: (Object error) {
        emit(state.copyWith(
          errorMessage: 'Unable to sync table orders: $error',
        ));
      },
    );

    final requestsStream = _orderRepository.watchServiceRequests(
      tableNumber: tableNumber,
      tenantId: tenantId,
    );

    _serviceRequestsSubscription = requestsStream.listen(
      (requests) {
        final previousById = {
          for (final req in state.activeServiceRequests) req.id: req,
        };
        String? statusNotification;
        for (final req in requests) {
          final prev = previousById[req.id];
          if (prev != null && prev.status != req.status) {
            if (req.status == ServiceRequestStatus.acknowledged) {
              statusNotification = req.type == ServiceRequestType.requestCheck
                  ? 'Waitstaff acknowledged your bill request for Table $tableNumber.'
                  : 'Waitstaff acknowledged your request for Table $tableNumber.';
            } else if (req.status == ServiceRequestStatus.completed) {
              statusNotification = req.type == ServiceRequestType.requestCheck
                  ? 'Bill request completed for Table $tableNumber.'
                  : 'Service request completed for Table $tableNumber.';
            }
          }
        }

        emit(state.copyWith(
          activeServiceRequests: requests,
          notificationMessage: statusNotification,
        ));
      },
      onError: (Object error) {
        emit(state.copyWith(
          errorMessage: 'Unable to sync service requests: $error',
        ));
      },
    );
  }

  Future<TableOrder?> submitOrder({
    required String tableNumber,
    required List<CartItem> items,
    String? tenantId,
  }) async {
    if (items.isEmpty) return null;

    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final highestRound = state.orderHistory.fold<int>(
        0,
        (maxRound, order) =>
            order.roundNumber > maxRound ? order.roundNumber : maxRound,
      );
      final roundNumber = highestRound + 1;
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
        errorMessage: 'Failed to dispatch order: $e',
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
        updatedLatest = match ?? (history.isNotEmpty ? history.last : null);
      } else if (history.isNotEmpty) {
        updatedLatest = history.last;
      }
      emit(state.copyWith(
        orderHistory: history,
        latestOrder: updatedLatest,
        clearLatestOrder: updatedLatest == null,
      ));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to load table orders: $e',
      ));
    }
  }

  Future<ServiceRequest?> callWaiter(
    String tableNumber, {
    String? tenantId,
    String? reason,
  }) async {
    emit(state.copyWith(isSendingServiceRequest: true, clearError: true));
    try {
      final req = await _orderRepository.sendServiceRequest(
        tableNumber: tableNumber,
        type: ServiceRequestType.callWaiter,
        tenantId: tenantId ?? _boundTenantId,
        reason: reason,
      );
      final reasonSuffix =
          (reason != null && reason.trim().isNotEmpty) ? ' ($reason)' : '';
      final updatedRequests = [
        req,
        ...state.activeServiceRequests.where((r) => r.id != req.id),
      ];
      emit(state.copyWith(
        isSendingServiceRequest: false,
        lastServiceRequest: req,
        activeServiceRequests: updatedRequests,
        notificationMessage:
            'Waiter notified for Table $tableNumber$reasonSuffix. Someone will be with you shortly.',
      ));
      return req;
    } catch (e) {
      emit(state.copyWith(
        isSendingServiceRequest: false,
        errorMessage: 'Failed to notify waitstaff: $e',
      ));
      return null;
    }
  }

  Future<ServiceRequest?> requestCheck(
    String tableNumber, {
    String? tenantId,
  }) async {
    emit(state.copyWith(isSendingServiceRequest: true, clearError: true));
    try {
      final req = await _orderRepository.sendServiceRequest(
        tableNumber: tableNumber,
        type: ServiceRequestType.requestCheck,
        tenantId: tenantId ?? _boundTenantId,
      );
      final updatedRequests = [
        req,
        ...state.activeServiceRequests.where((r) => r.id != req.id),
      ];
      emit(state.copyWith(
        isSendingServiceRequest: false,
        lastServiceRequest: req,
        activeServiceRequests: updatedRequests,
        notificationMessage:
            'Bill request sent for Table $tableNumber. Staff will bring your receipt.',
      ));
      return req;
    } catch (e) {
      emit(state.copyWith(
        isSendingServiceRequest: false,
        errorMessage: 'Failed to request bill: $e',
      ));
      return null;
    }
  }

  Future<bool> cancelServiceRequest(String requestId) async {
    emit(state.copyWith(clearError: true));
    try {
      await _orderRepository.cancelServiceRequest(requestId: requestId);
      final updated = state.activeServiceRequests
          .where((req) => req.id != requestId)
          .toList();
      emit(state.copyWith(
        activeServiceRequests: updated,
        notificationMessage: 'Service request cancelled.',
      ));
      return true;
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to cancel service request: $e',
      ));
      return false;
    }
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

  void dismissError() {
    emit(state.copyWith(clearError: true));
  }

  @override
  Future<void> close() {
    _ordersSubscription?.cancel();
    _serviceRequestsSubscription?.cancel();
    return super.close();
  }
}
