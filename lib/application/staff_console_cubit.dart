import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/entities/service_request.dart';
import '../domain/entities/table_order.dart';
import '../domain/repositories/staff_console_repository.dart';

class StaffConsoleState extends Equatable {
  final bool isLoading;
  final List<TableOrder> activeOrders;
  final List<ServiceRequest> activeServiceRequests;
  final Set<String> busyOrderIds;
  final Set<String> busyRequestIds;
  final Set<String> busySettlementTables;
  final String? errorMessage;
  final String? notificationMessage;

  const StaffConsoleState({
    this.isLoading = false,
    this.activeOrders = const [],
    this.activeServiceRequests = const [],
    this.busyOrderIds = const {},
    this.busyRequestIds = const {},
    this.busySettlementTables = const {},
    this.errorMessage,
    this.notificationMessage,
  });

  Map<String, List<TableOrder>> get ordersGroupedByTable {
    final grouped = <String, List<TableOrder>>{};
    for (final order in activeOrders) {
      grouped.putIfAbsent(order.tableNumber, () => []).add(order);
    }

    final tableEntries = grouped.entries.toList()
      ..sort((a, b) {
        final earliestA = a.value
            .map((o) => o.timestamp)
            .reduce((x, y) => x.isBefore(y) ? x : y);
        final earliestB = b.value
            .map((o) => o.timestamp)
            .reduce((x, y) => x.isBefore(y) ? x : y);
        final cmp = earliestA.compareTo(earliestB);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });

    final result = <String, List<TableOrder>>{};
    for (final entry in tableEntries) {
      final sortedRounds = List<TableOrder>.from(entry.value)
        ..sort((a, b) {
          final roundCmp = a.roundNumber.compareTo(b.roundNumber);
          return roundCmp != 0 ? roundCmp : a.timestamp.compareTo(b.timestamp);
        });
      result[entry.key] = List<TableOrder>.unmodifiable(sortedRounds);
    }
    return Map<String, List<TableOrder>>.unmodifiable(result);
  }

  Set<String> get tablesReadyToSettle => {
    for (final entry in ordersGroupedByTable.entries)
      if (entry.value.every((order) => order.status == OrderStatus.served))
        entry.key,
  };

  Map<String, ServiceRequest> get billRequestsByTable {
    final bills = <String, ServiceRequest>{};
    for (final request in activeServiceRequests) {
      if (request.type == ServiceRequestType.requestCheck) {
        bills.putIfAbsent(request.tableNumber, () => request);
      }
    }
    return bills;
  }

  int get pendingServiceRequestCount => activeServiceRequests
      .where((r) => r.status == ServiceRequestStatus.pending)
      .length;

  StaffConsoleState copyWith({
    bool? isLoading,
    List<TableOrder>? activeOrders,
    List<ServiceRequest>? activeServiceRequests,
    Set<String>? busyOrderIds,
    Set<String>? busyRequestIds,
    Set<String>? busySettlementTables,
    String? errorMessage,
    String? notificationMessage,
    bool clearError = false,
    bool clearNotification = false,
  }) {
    return StaffConsoleState(
      isLoading: isLoading ?? this.isLoading,
      activeOrders: activeOrders ?? this.activeOrders,
      activeServiceRequests:
          activeServiceRequests ?? this.activeServiceRequests,
      busyOrderIds: busyOrderIds ?? this.busyOrderIds,
      busyRequestIds: busyRequestIds ?? this.busyRequestIds,
      busySettlementTables: busySettlementTables ?? this.busySettlementTables,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      notificationMessage: clearNotification
          ? null
          : (notificationMessage ?? this.notificationMessage),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        activeOrders,
        activeServiceRequests,
        busyOrderIds,
        busyRequestIds,
        busySettlementTables,
        errorMessage,
        notificationMessage,
      ];
}

class StaffConsoleCubit extends Cubit<StaffConsoleState> {
  final StaffConsoleRepository _repository;
  StreamSubscription<List<TableOrder>>? _ordersSubscription;
  StreamSubscription<List<ServiceRequest>>? _requestsSubscription;
  String? _activeTenantId;

  StaffConsoleCubit(this._repository) : super(const StaffConsoleState());

  String _cleanErrorMessage(Object error) {
    var message = error.toString().trim();
    const prefixes = ['Bad state: ', 'Exception: ', 'StateError: '];
    for (final prefix in prefixes) {
      if (message.startsWith(prefix)) {
        message = message.substring(prefix.length).trim();
      }
    }
    return message.isNotEmpty ? message : 'An unexpected error occurred.';
  }

  void startWatching({required String tenantId}) {
    _ordersSubscription?.cancel();
    _requestsSubscription?.cancel();
    _activeTenantId = tenantId;

    emit(state.copyWith(isLoading: true, clearError: true));

    _ordersSubscription =
        _repository.watchActiveOrders(tenantId: tenantId).listen(
      (orders) {
        final active = orders
            .where((o) => o.status != OrderStatus.paid)
            .toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        emit(state.copyWith(
          isLoading: false,
          activeOrders: List<TableOrder>.unmodifiable(active),
        ));
      },
      onError: (Object error) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: _cleanErrorMessage(error),
        ));
      },
      onDone: () {
        if (state.isLoading) {
          emit(state.copyWith(isLoading: false));
        }
      },
    );

    _requestsSubscription =
        _repository.watchActiveServiceRequests(tenantId: tenantId).listen(
      (requests) {
        final active = requests
            .where((r) =>
                r.status == ServiceRequestStatus.pending ||
                r.status == ServiceRequestStatus.acknowledged)
            .toList()
          ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
        emit(state.copyWith(
          isLoading: false,
          activeServiceRequests: List<ServiceRequest>.unmodifiable(active),
        ));
      },
      onError: (Object error) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: _cleanErrorMessage(error),
        ));
      },
      onDone: () {
        if (state.isLoading) {
          emit(state.copyWith(isLoading: false));
        }
      },
    );
  }

  OrderStatus? _nextStatusFor(OrderStatus current) {
    switch (current) {
      case OrderStatus.dispatched:
        return OrderStatus.inPreparation;
      case OrderStatus.inPreparation:
        return OrderStatus.served;
      case OrderStatus.served:
        return OrderStatus.paid;
      case OrderStatus.paid:
        return null;
    }
  }

  String _statusLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.dispatched:
        return 'Dispatched';
      case OrderStatus.inPreparation:
        return 'In Preparation';
      case OrderStatus.served:
        return 'Served';
      case OrderStatus.paid:
        return 'Paid';
    }
  }

  Future<bool> advanceOrderStatus(TableOrder order) async {
    final nextStatus = _nextStatusFor(order.status);
    if (nextStatus == null) {
      emit(state.copyWith(errorMessage: 'Order is already settled.'));
      return false;
    }
    if (state.busyOrderIds.contains(order.id)) {
      return false;
    }

    emit(state.copyWith(
      busyOrderIds: {...state.busyOrderIds, order.id},
      clearError: true,
    ));

    try {
      final updated = await _repository.advanceOrderStatus(
        orderId: order.id,
        nextStatus: nextStatus,
      );

      final updatedOrders = state.activeOrders
          .map((o) => o.id == updated.id ? updated : o)
          .where((o) => o.status != OrderStatus.paid)
          .toList();

      final remainingBusy = Set<String>.from(state.busyOrderIds)
        ..remove(order.id);

      emit(state.copyWith(
        activeOrders: List<TableOrder>.unmodifiable(updatedOrders),
        busyOrderIds: remainingBusy,
        notificationMessage:
            'Table ${order.tableNumber} Round ${order.roundNumber} marked ${_statusLabel(updated.status)}.',
      ));
      return true;
    } catch (e) {
      final remainingBusy = Set<String>.from(state.busyOrderIds)
        ..remove(order.id);
      emit(state.copyWith(
        busyOrderIds: remainingBusy,
        errorMessage: _cleanErrorMessage(e),
      ));
      return false;
    }
  }

  Future<bool> acknowledgeRequest(String requestId) async {
    if (state.busyRequestIds.contains(requestId)) {
      return false;
    }
    final existing = state.activeServiceRequests
        .where((r) => r.id == requestId)
        .firstOrNull;
    if (existing != null && existing.status != ServiceRequestStatus.pending) {
      emit(state.copyWith(
        errorMessage: 'Only pending requests can be acknowledged.',
      ));
      return false;
    }

    emit(state.copyWith(
      busyRequestIds: {...state.busyRequestIds, requestId},
      clearError: true,
    ));

    try {
      final updated = await _repository.triageServiceRequest(
        requestId: requestId,
        nextStatus: ServiceRequestStatus.acknowledged,
      );

      final updatedRequests = state.activeServiceRequests
          .map((r) => r.id == updated.id ? updated : r)
          .toList();
      final remainingBusy = Set<String>.from(state.busyRequestIds)
        ..remove(requestId);

      emit(state.copyWith(
        activeServiceRequests:
            List<ServiceRequest>.unmodifiable(updatedRequests),
        busyRequestIds: remainingBusy,
        notificationMessage: 'Service request acknowledged.',
      ));
      return true;
    } catch (e) {
      final remainingBusy = Set<String>.from(state.busyRequestIds)
        ..remove(requestId);
      emit(state.copyWith(
        busyRequestIds: remainingBusy,
        errorMessage: _cleanErrorMessage(e),
      ));
      return false;
    }
  }

  Future<bool> completeRequest(String requestId) async {
    if (state.busyRequestIds.contains(requestId)) {
      return false;
    }
    final existing = state.activeServiceRequests
        .where((r) => r.id == requestId)
        .firstOrNull;
    if (existing != null &&
        (existing.status == ServiceRequestStatus.completed ||
            existing.status == ServiceRequestStatus.cancelled)) {
      emit(state.copyWith(
        errorMessage: 'Service request is already closed.',
      ));
      return false;
    }

    emit(state.copyWith(
      busyRequestIds: {...state.busyRequestIds, requestId},
      clearError: true,
    ));

    try {
      await _repository.triageServiceRequest(
        requestId: requestId,
        nextStatus: ServiceRequestStatus.completed,
      );

      final updatedRequests = state.activeServiceRequests
          .where((r) => r.id != requestId)
          .toList();
      final remainingBusy = Set<String>.from(state.busyRequestIds)
        ..remove(requestId);

      emit(state.copyWith(
        activeServiceRequests:
            List<ServiceRequest>.unmodifiable(updatedRequests),
        busyRequestIds: remainingBusy,
        notificationMessage: 'Service request completed.',
      ));
      return true;
    } catch (e) {
      final remainingBusy = Set<String>.from(state.busyRequestIds)
        ..remove(requestId);
      emit(state.copyWith(
        busyRequestIds: remainingBusy,
        errorMessage: _cleanErrorMessage(e),
      ));
      return false;
    }
  }

  Future<int?> settleTable({
    required String tableNumber,
    String? billRequestId,
    String? tenantId,
  }) async {
    if (state.busySettlementTables.contains(tableNumber)) {
      return null;
    }

    final effectiveTenantId = tenantId ?? _activeTenantId ?? '';
    emit(state.copyWith(
      busySettlementTables: {...state.busySettlementTables, tableNumber},
      clearError: true,
    ));

    try {
      final settledCount = await _repository.settleTable(
        tenantId: effectiveTenantId,
        tableNumber: tableNumber,
        billRequestId: billRequestId,
      );

      final updatedOrders = state.activeOrders
          .where((o) => o.tableNumber != tableNumber)
          .toList();
      final updatedRequests = state.activeServiceRequests.where((r) {
        if (billRequestId != null && r.id == billRequestId) return false;
        if (r.tableNumber == tableNumber &&
            r.type == ServiceRequestType.requestCheck) {
          return false;
        }
        return true;
      }).toList();

      final remainingBusy = Set<String>.from(state.busySettlementTables)
        ..remove(tableNumber);

      emit(state.copyWith(
        activeOrders: List<TableOrder>.unmodifiable(updatedOrders),
        activeServiceRequests:
            List<ServiceRequest>.unmodifiable(updatedRequests),
        busySettlementTables: remainingBusy,
        notificationMessage: settledCount == 1
            ? 'Settled 1 order for Table $tableNumber.'
            : 'Settled $settledCount orders for Table $tableNumber.',
      ));
      return settledCount;
    } catch (e) {
      final remainingBusy = Set<String>.from(state.busySettlementTables)
        ..remove(tableNumber);
      emit(state.copyWith(
        busySettlementTables: remainingBusy,
        errorMessage: _cleanErrorMessage(e),
      ));
      return null;
    }
  }

  void dismissError() {
    emit(state.copyWith(clearError: true));
  }

  void dismissNotification() {
    emit(state.copyWith(clearNotification: true));
  }

  @override
  Future<void> close() async {
    await _ordersSubscription?.cancel();
    await _requestsSubscription?.cancel();
    return super.close();
  }
}
