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

  OrderCubit(this._orderRepository) : super(const OrderState());

  Future<TableOrder?> submitOrder(String tableNumber, List<CartItem> items) async {
    if (items.isEmpty) return null;

    emit(state.copyWith(isSubmitting: true, errorMessage: null));
    try {
      final roundNumber = state.orderHistory.length + 1;
      final order = await _orderRepository.placeOrder(
        tableNumber: tableNumber,
        items: items,
        roundNumber: roundNumber,
      );

      final updatedHistory = List<TableOrder>.from(state.orderHistory)..add(order);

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

  Future<void> loadOrderHistory(String tableNumber) async {
    try {
      final history = await _orderRepository.getOrderHistory(tableNumber);
      emit(state.copyWith(orderHistory: history));
    } catch (_) {}
  }

  Future<void> callWaiter(String tableNumber) async {
    try {
      final req = await _orderRepository.sendServiceRequest(
        tableNumber: tableNumber,
        type: ServiceRequestType.callWaiter,
      );
      emit(state.copyWith(
        lastServiceRequest: req,
        notificationMessage: 'Waiter notified for Table $tableNumber. Someone will be with you shortly.',
      ));
    } catch (_) {}
  }

  Future<void> requestCheck(String tableNumber) async {
    try {
      final req = await _orderRepository.sendServiceRequest(
        tableNumber: tableNumber,
        type: ServiceRequestType.requestCheck,
      );
      emit(state.copyWith(
        lastServiceRequest: req,
        notificationMessage: 'Bill request sent for Table $tableNumber. Staff will bring your receipt.',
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
}

