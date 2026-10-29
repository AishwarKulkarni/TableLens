import 'package:flutter/material.dart';
import '../../../core/domain/models/venue.dart';
import '../../../core/domain/models/restaurant_table.dart';
import '../../../core/domain/models/venue_theme.dart';
import '../../../core/domain/models/menu_category.dart';
import '../../../core/domain/models/dish.dart';
import '../../../core/domain/models/order.dart';
import '../../../core/domain/models/order_draft.dart';
import '../../../core/gateway/tablelens_gateway.dart';
import '../services/order_storage_adapter.dart';

/// State and interaction controller for the Customer AR Viewer (/v/:slug/table/:id).
/// Manages category & dish browsing, camera permissions, Studio Backdrop mode,
/// and in-session cart, special instructions, order submission & rescan hydration.
class CustomerArViewerController extends ChangeNotifier {
  final Venue venue;
  final RestaurantTable table;
  final VenueTheme theme;
  final List<MenuCategory> categories;
  final List<Dish> allDishes;
  final OrderRepository? _orderRepository;
  final OrderStorageAdapter? _storageAdapter;

  int _activeCategoryIndex = 0;
  int _activeDishIndex = 0;
  bool _cameraPermissionGranted = true;
  bool _isStudioBackdropMode = false;

  final List<OrderDraftItem> _cartItems = [];
  Order? _activeOrder;
  bool _isSubmittingOrder = false;
  String? _submissionError;

  CustomerArViewerController({
    required this.venue,
    required this.table,
    required this.theme,
    required this.categories,
    required List<Dish> dishes,
    bool initialStudioMode = false,
    OrderRepository? orderRepository,
    OrderStorageAdapter? storageAdapter,
  })  : allDishes = List.unmodifiable(dishes),
        _isStudioBackdropMode = initialStudioMode,
        _orderRepository = orderRepository,
        _storageAdapter = storageAdapter;

  int get activeCategoryIndex => _activeCategoryIndex;
  int get activeDishIndex => _activeDishIndex;
  bool get cameraPermissionGranted => _cameraPermissionGranted;
  bool get isStudioBackdropMode => _isStudioBackdropMode;

  MenuCategory get activeCategory => categories.isNotEmpty
      ? categories[_activeCategoryIndex]
      : const MenuCategory(id: '', venueId: '', name: 'Menu', sortOrder: 0);

  List<Dish> get currentCategoryDishes {
    if (categories.isEmpty) return const [];
    final catId = activeCategory.id;
    final list = allDishes.where((d) => d.categoryId == catId).toList();
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  /// Pure getter: does not mutate controller state
  Dish? get currentDish {
    final dishes = currentCategoryDishes;
    if (dishes.isEmpty) return null;
    final index = _activeDishIndex < dishes.length ? _activeDishIndex : 0;
    return dishes[index];
  }

  bool get has3dModel => currentDish?.modelGlbPath != null && currentDish!.modelGlbPath!.trim().isNotEmpty;
  bool get isSoldOut => currentDish != null && !currentDish!.isAvailable;

  // Cart & Order state getters
  List<OrderDraftItem> get cartItems => List.unmodifiable(_cartItems);
  int get cartItemCount => _cartItems.fold(0, (sum, item) => sum + item.quantity);
  int get cartSubtotalPaise => _cartItems.fold(0, (sum, item) => sum + (item.dish.priceInPaise * item.quantity));
  int get cartTotalPaise => cartSubtotalPaise;
  bool get isCartEmpty => _cartItems.isEmpty;
  Order? get activeOrder => _activeOrder;
  bool get isSubmittingOrder => _isSubmittingOrder;
  String? get submissionError => _submissionError;

  /// Switches active category and resets dish index to 0 per T017 spec.
  void selectCategory(int index) {
    if (index < 0 || index >= categories.length || index == _activeCategoryIndex) {
      return;
    }
    _activeCategoryIndex = index;
    _activeDishIndex = 0;
    notifyListeners();
  }

  /// Cycles to next dish in current category (loops back to 0 at end).
  void nextDish() {
    final dishes = currentCategoryDishes;
    if (dishes.length <= 1) return;
    _activeDishIndex = (_activeDishIndex + 1) % dishes.length;
    notifyListeners();
  }

  /// Cycles to previous dish in current category (loops to end at 0).
  void previousDish() {
    final dishes = currentCategoryDishes;
    if (dishes.length <= 1) return;
    _activeDishIndex = (_activeDishIndex - 1 + dishes.length) % dishes.length;
    notifyListeners();
  }

  /// Handles horizontal swipe gesture:
  /// Threshold: drag > 40px or velocity > 300 dp/s
  bool handleSwipe({
    required double dragDistance,
    required Velocity velocity,
  }) {
    final vx = velocity.pixelsPerSecond.dx;
    const distanceThreshold = 40.0;
    const velocityThreshold = 300.0;

    // Swiping Left (drag < -40 or vx < -300) -> Next dish
    if (dragDistance < -distanceThreshold || vx < -velocityThreshold) {
      nextDish();
      return true;
    }

    // Swiping Right (drag > 40 or vx > 300) -> Previous dish
    if (dragDistance > distanceThreshold || vx > velocityThreshold) {
      previousDish();
      return true;
    }

    return false;
  }

  /// Sets camera permission state. If denied, transitions smoothly to Studio 3D Backdrop Mode.
  void setCameraPermission({required bool granted}) {
    _cameraPermissionGranted = granted;
    if (!granted) {
      _isStudioBackdropMode = true;
    }
    notifyListeners();
  }

  /// Toggles between camera AR and Studio Backdrop Mode manually.
  void toggleStudioBackdropMode() {
    _isStudioBackdropMode = !_isStudioBackdropMode;
    notifyListeners();
  }

  // --- Cart & Order Operations ---

  /// Adds [dish] to in-memory cart line items.
  /// If item with matching dish ID and special instructions already exists, increments quantity.
  void addToCart(Dish dish, {int quantity = 1, String? specialRequest}) {
    if (!dish.isAvailable || quantity <= 0) return;

    final trimmedRequest = specialRequest?.trim();
    final normalizedRequest = (trimmedRequest != null && trimmedRequest.isNotEmpty)
        ? trimmedRequest
        : null;

    final existingIndex = _cartItems.indexWhere((item) =>
        item.dish.id == dish.id &&
        item.specialRequest == normalizedRequest);

    if (existingIndex >= 0) {
      final existing = _cartItems[existingIndex];
      _cartItems[existingIndex] = existing.copyWith(
        quantity: existing.quantity + quantity,
      );
    } else {
      _cartItems.add(OrderDraftItem(
        dish: dish,
        quantity: quantity,
        specialRequest: normalizedRequest,
      ));
    }
    notifyListeners();
  }

  /// Updates quantity for cart line item at [index]. If quantity <= 0, removes item.
  void updateQuantity(int index, int quantity) {
    if (index < 0 || index >= _cartItems.length) return;
    if (quantity <= 0) {
      _cartItems.removeAt(index);
    } else {
      _cartItems[index] = _cartItems[index].copyWith(quantity: quantity);
    }
    notifyListeners();
  }

  /// Updates per-item special request instructions for item at [index].
  void updateSpecialRequest(int index, String? specialRequest) {
    if (index < 0 || index >= _cartItems.length) return;
    final trimmed = specialRequest?.trim();
    _cartItems[index] = _cartItems[index].copyWith(
      specialRequest: (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
    );
    notifyListeners();
  }

  /// Removes cart item at [index].
  void removeCartItem(int index) {
    if (index < 0 || index >= _cartItems.length) return;
    _cartItems.removeAt(index);
    notifyListeners();
  }

  /// Clears in-memory cart.
  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }

  /// Clears current submission error banner.
  void clearSubmissionError() {
    _submissionError = null;
    notifyListeners();
  }

  /// Dispatches active cart via [OrderRepository]. Freezes dish_name_snapshot and dish_price_snapshot,
  /// caches returned order UUID to local storage under `{venue_id}_{table_number}`,
  /// sets activeOrder, and clears in-memory cart.
  /// If submission fails, preserves cart in memory and sets submissionError.
  Future<OrderSubmissionResult?> submitOrder() async {
    if (_cartItems.isEmpty || _orderRepository == null) return null;

    _isSubmittingOrder = true;
    _submissionError = null;
    notifyListeners();

    try {
      final draft = OrderDraft(
        venueId: venue.id,
        tableNumber: table.tableNumber,
        tableId: table.id,
        items: List.of(_cartItems),
      );

      final result = await _orderRepository.submitOrder(draft);

      // Cache returned order UUID to localStorage under {venue_id}_{table_number}
      await _storageAdapter?.saveOrderToken(
        venueId: venue.id,
        tableNumber: table.tableNumber,
        orderId: result.orderId,
      );

      if (result.order is Order) {
        _activeOrder = result.order as Order;
      }

      _cartItems.clear();
      _isSubmittingOrder = false;
      notifyListeners();
      return result;
    } catch (e) {
      _submissionError = 'Unable to reach kitchen. Please check your connection.';
      _isSubmittingOrder = false;
      notifyListeners();
      return null;
    }
  }

  /// Retries submitting the preserved cart in memory after network error.
  Future<OrderSubmissionResult?> retrySubmitOrder() => submitOrder();

  /// Hydrates previously submitted order from localStorage on rescan.
  Future<void> hydrateExistingOrder() async {
    if (_storageAdapter == null || _orderRepository == null) return;
    try {
      final token = await _storageAdapter.getOrderToken(
        venueId: venue.id,
        tableNumber: table.tableNumber,
      );
      if (token != null && token.isNotEmpty) {
        final order = await _orderRepository.getOrderByToken(token);
        if (order != null) {
          _activeOrder = order;
          notifyListeners();
        }
      }
    } catch (_) {
      // Graceful fallback
    }
  }
}
