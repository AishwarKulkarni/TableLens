import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/dish_modifier.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/repositories/cart_repository.dart';

class CartState extends Equatable {
  final List<CartItem> items;
  final String? tableNumber;
  final bool isOverlayOpen;

  const CartState({
    this.items = const [],
    this.tableNumber,
    this.isOverlayOpen = false,
  });

  int get totalItemCount => items.fold<int>(0, (sum, i) => sum + i.quantity);
  double get totalAmount =>
      items.fold<double>(0.0, (sum, i) => sum + i.totalPrice);
  bool get isEmpty => items.isEmpty;

  CartState copyWith({
    List<CartItem>? items,
    String? tableNumber,
    bool? isOverlayOpen,
  }) {
    return CartState(
      items: items ?? this.items,
      tableNumber: tableNumber ?? this.tableNumber,
      isOverlayOpen: isOverlayOpen ?? this.isOverlayOpen,
    );
  }

  @override
  List<Object?> get props => [items, tableNumber, isOverlayOpen];
}

class CartCubit extends Cubit<CartState> {
  final CartRepository _cartRepository;
  int _idCounter = 0;
  int _mutationEpoch = 0;
  int _clearEpoch = 0;
  int _bindToken = 0;
  bool _isBinding = false;

  CartCubit(this._cartRepository) : super(const CartState());

  Future<void> bindTable(String tableNumber) async {
    final bindToken = ++_bindToken;
    final epochBeforeLoad = _mutationEpoch;
    final clearEpochBeforeLoad = _clearEpoch;
    _isBinding = true;
    final changingTable = state.tableNumber != null && state.tableNumber != tableNumber;
    emit(state.copyWith(
      tableNumber: tableNumber,
      items: changingTable ? const [] : null,
    ));

    try {
      final loaded = await _cartRepository.loadCart(tableNumber);
      if (isClosed || bindToken != _bindToken || state.tableNumber != tableNumber) {
        return;
      }

      if (_mutationEpoch == epochBeforeLoad) {
        emit(state.copyWith(items: loaded));
        return;
      }

      final base = _clearEpoch == clearEpochBeforeLoad
          ? loaded
          : const <CartItem>[];
      final merged = List<CartItem>.from(base);
      for (final pendingItem in state.items) {
        final normalizedPendingNotes =
            _normalizeInstructions(pendingItem.specialInstructions);
        final existingIndex = merged.indexWhere(
          (ci) =>
              ci.item.id == pendingItem.item.id &&
              _normalizeInstructions(ci.specialInstructions) ==
                  normalizedPendingNotes &&
              _sameModifiers(ci.selectedModifiers, pendingItem.selectedModifiers),
        );
        if (existingIndex >= 0) {
          final existing = merged[existingIndex];
          merged[existingIndex] = existing.copyWith(
            quantity: existing.quantity + pendingItem.quantity,
          );
        } else {
          merged.add(pendingItem);
        }
      }

      emit(state.copyWith(items: merged));
      await _cartRepository.saveCart(tableNumber, merged);
    } finally {
      if (bindToken == _bindToken) {
        _isBinding = false;
      }
    }
  }

  String? _normalizeInstructions(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  bool _sameModifiers(List<SelectedModifier> a, List<SelectedModifier> b) {
    if (a.length != b.length) return false;
    final idsA = a.map((m) => m.optionId).toList()..sort();
    final idsB = b.map((m) => m.optionId).toList()..sort();
    for (var i = 0; i < idsA.length; i++) {
      if (idsA[i] != idsB[i]) return false;
    }
    return true;
  }

  Future<void> addItem(
    MenuItem item, {
    int quantity = 1,
    String? specialInstructions,
    List<SelectedModifier> selectedModifiers = const [],
  }) async {
    _mutationEpoch++;
    final safeQuantity = quantity < 1 ? 1 : quantity;
    final normalizedInstructions = _normalizeInstructions(specialInstructions);
    final current = List<CartItem>.from(state.items);

    final existingIndex = current.indexWhere(
      (ci) =>
          ci.item.id == item.id &&
          _normalizeInstructions(ci.specialInstructions) ==
              normalizedInstructions &&
          _sameModifiers(ci.selectedModifiers, selectedModifiers),
    );

    if (existingIndex >= 0) {
      final existing = current[existingIndex];
      current[existingIndex] =
          existing.copyWith(quantity: existing.quantity + safeQuantity);
    } else {
      current.add(
        CartItem(
          id: 'ci-${DateTime.now().microsecondsSinceEpoch}-${++_idCounter}',
          item: item,
          quantity: safeQuantity,
          specialInstructions: normalizedInstructions,
          selectedModifiers: List<SelectedModifier>.unmodifiable(
            selectedModifiers,
          ),
        ),
      );
    }

    emit(state.copyWith(items: current));
    if (state.tableNumber != null && !_isBinding) {
      await _cartRepository.saveCart(state.tableNumber!, current);
    }
  }

  Future<void> updateItem(
    String cartItemId, {
    required int quantity,
    required String? specialInstructions,
    required List<SelectedModifier> selectedModifiers,
  }) async {
    final current = List<CartItem>.from(state.items);
    final index = current.indexWhere((item) => item.id == cartItemId);
    if (index < 0 || quantity < 1) return;

    final item = current[index];
    final notes = _normalizeInstructions(specialInstructions);
    final matchingIndex = current.indexWhere(
      (other) =>
          other.id != item.id &&
          other.item.id == item.item.id &&
          _normalizeInstructions(other.specialInstructions) == notes &&
          _sameModifiers(other.selectedModifiers, selectedModifiers),
    );
    if (matchingIndex >= 0) {
      final matching = current[matchingIndex];
      current[matchingIndex] = matching.copyWith(
        quantity: matching.quantity + quantity,
      );
      current.removeAt(index);
    } else {
      current[index] = CartItem(
        id: item.id,
        item: item.item,
        quantity: quantity,
        specialInstructions: notes,
        selectedModifiers: List.unmodifiable(selectedModifiers),
      );
    }
    _mutationEpoch++;
    emit(state.copyWith(items: current));
    if (state.tableNumber != null && !_isBinding) {
      await _cartRepository.saveCart(state.tableNumber!, current);
    }
  }

  Future<void> updateQuantity(String cartItemId, int newQuantity) async {
    final current = List<CartItem>.from(state.items);
    final index = current.indexWhere((ci) => ci.id == cartItemId);
    if (index >= 0) {
      _mutationEpoch++;
      if (newQuantity <= 0) {
        current.removeAt(index);
      } else {
        current[index] = current[index].copyWith(quantity: newQuantity);
      }
      emit(state.copyWith(items: current));
      if (state.tableNumber != null && !_isBinding) {
        await _cartRepository.saveCart(state.tableNumber!, current);
      }
    }
  }

  Future<void> removeItem(String cartItemId) async {
    await updateQuantity(cartItemId, 0);
  }

  Future<void> clearCart() async {
    _mutationEpoch++;
    _clearEpoch++;
    emit(state.copyWith(items: []));
    if (state.tableNumber != null && !_isBinding) {
      await _cartRepository.clearCart(state.tableNumber!);
    }
  }

  void openCartOverlay() {
    emit(state.copyWith(isOverlayOpen: true));
  }

  void closeCartOverlay() {
    emit(state.copyWith(isOverlayOpen: false));
  }
}
