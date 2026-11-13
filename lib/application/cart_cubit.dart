import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/cart_item.dart';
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
  double get totalAmount => items.fold<double>(0.0, (sum, i) => sum + i.totalPrice);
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

  CartCubit(this._cartRepository) : super(const CartState());

  Future<void> bindTable(String tableNumber) async {
    emit(state.copyWith(tableNumber: tableNumber));
    final loaded = await _cartRepository.loadCart(tableNumber);
    emit(state.copyWith(items: loaded));
  }

  Future<void> addItem(MenuItem item, {String? specialInstructions}) async {
    final current = List<CartItem>.from(state.items);
    final existingIndex = current.indexWhere(
      (ci) => ci.item.id == item.id && ci.specialInstructions == specialInstructions,
    );

    if (existingIndex >= 0) {
      final existing = current[existingIndex];
      current[existingIndex] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      current.add(
        CartItem(
          id: 'ci-${DateTime.now().millisecondsSinceEpoch}-${current.length}',
          item: item,
          quantity: 1,
          specialInstructions: specialInstructions,
        ),
      );
    }

    emit(state.copyWith(items: current));
    if (state.tableNumber != null) {
      await _cartRepository.saveCart(state.tableNumber!, current);
    }
  }

  Future<void> updateQuantity(String cartItemId, int newQuantity) async {
    final current = List<CartItem>.from(state.items);
    final index = current.indexWhere((ci) => ci.id == cartItemId);
    if (index >= 0) {
      if (newQuantity <= 0) {
        current.removeAt(index);
      } else {
        current[index] = current[index].copyWith(quantity: newQuantity);
      }
      emit(state.copyWith(items: current));
      if (state.tableNumber != null) {
        await _cartRepository.saveCart(state.tableNumber!, current);
      }
    }
  }

  Future<void> removeItem(String cartItemId) async {
    await updateQuantity(cartItemId, 0);
  }

  Future<void> clearCart() async {
    emit(state.copyWith(items: []));
    if (state.tableNumber != null) {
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

