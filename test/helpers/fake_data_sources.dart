import 'dart:async';

import 'package:table_lens/data/datasources/menu_remote_data_source.dart';
import 'package:table_lens/data/datasources/order_remote_data_source.dart';
import 'package:table_lens/data/dtos/dtos.dart';

class FakeMenuRemoteDataSource implements MenuRemoteDataSource {
  final bool shouldThrow;
  final String errorMessage;

  FakeMenuRemoteDataSource({
    this.shouldThrow = false,
    this.errorMessage = 'Supabase connection failed',
  });

  static const _tenantUuid = '11111111-1111-4111-8111-000000000001';

  static const _profile = TenantDto(
    id: _tenantUuid,
    slug: 'saffron-spice',
    name: 'Saffron & Spice - Indian Kitchen & Tandoor',
    location: 'Indiranagar, Bengaluru, India',
    logoUrl: 'https://example.com/saffron-logo.png',
    heroImageUrl: 'https://example.com/saffron-hero.jpg',
    currencyCode: '₹',
    currencyDecimals: 0,
    isVerified: true,
    isActive: true,
  );

  static const _categories = [
    CategoryDto(
      id: 'c-special',
      tenantId: _tenantUuid,
      name: "Chef's Special",
      sortOrder: 1,
    ),
    CategoryDto(
      id: 'c-chaat',
      tenantId: _tenantUuid,
      name: 'Starters & Chaat',
      sortOrder: 2,
    ),
    CategoryDto(
      id: 'c-tandoor',
      tenantId: _tenantUuid,
      name: 'Tandoor & Kebabs',
      sortOrder: 3,
    ),
    CategoryDto(
      id: 'c-curries',
      tenantId: _tenantUuid,
      name: 'Curries & Main Course',
      sortOrder: 4,
    ),
    CategoryDto(
      id: 'c-biryani',
      tenantId: _tenantUuid,
      name: 'Biryani & Rice',
      sortOrder: 5,
    ),
    CategoryDto(
      id: 'c-breads',
      tenantId: _tenantUuid,
      name: 'Artisanal Breads',
      sortOrder: 6,
    ),
    CategoryDto(
      id: 'c-desserts',
      tenantId: _tenantUuid,
      name: 'Desserts & Beverages',
      sortOrder: 7,
    ),
  ];

  static const _items = [
    MenuItemDto(
      id: 'dish-butter-chicken',
      tenantId: _tenantUuid,
      categoryId: 'c-special',
      name: 'Old Delhi Butter Chicken',
      description: 'Char-grilled tandoori chicken in velvety tomato makhani gravy.',
      price: 495,
      imageUrl: 'https://example.com/butter-chicken.jpg',
      dietaryTags: ['nonVeg', 'glutenFree'],
      rating: 4.9,
    ),
    MenuItemDto(
      id: 'dish-dal-bukhara',
      tenantId: _tenantUuid,
      categoryId: 'c-special',
      name: 'Smoked Dal Bukhara',
      description: 'Slow-simmered whole black urad lentils with cream.',
      price: 395,
      imageUrl: 'https://example.com/dal.jpg',
      dietaryTags: ['vegetarian', 'glutenFree'],
      rating: 4.9,
    ),
    MenuItemDto(
      id: 'dish-palak-chaat',
      tenantId: _tenantUuid,
      categoryId: 'c-chaat',
      name: 'Crispy Palak Patta Chaat',
      description: 'Crisp spinach leaves with yogurt and tamarind glaze.',
      price: 265,
      imageUrl: 'https://example.com/chaat.jpg',
      dietaryTags: ['vegetarian'],
      rating: 4.8,
    ),
    MenuItemDto(
      id: 'dish-paneer-tikka',
      tenantId: _tenantUuid,
      categoryId: 'c-tandoor',
      name: 'Paneer Tikka Angaara',
      description: 'Charred cottage cheese cubes roasted in clay tandoor.',
      price: 375,
      imageUrl: 'https://example.com/paneer-tikka.jpg',
      dietaryTags: ['vegetarian', 'glutenFree'],
      rating: 4.8,
    ),
    MenuItemDto(
      id: 'dish-hyderabadi-biryani',
      tenantId: _tenantUuid,
      categoryId: 'c-biryani',
      name: 'Hyderabadi Chicken Dum Biryani',
      description: 'Aged basmati rice slow-cooked with saffron and spiced chicken.',
      price: 475,
      imageUrl: 'https://example.com/biryani.jpg',
      dietaryTags: ['nonVeg', 'spicy', 'halal'],
      rating: 4.9,
    ),
    MenuItemDto(
      id: 'dish-garlic-naan',
      tenantId: _tenantUuid,
      categoryId: 'c-breads',
      name: 'Roasted Garlic & Coriander Naan',
      description: 'Clay-oven flatbread brushed with roasted garlic butter.',
      price: 115,
      imageUrl: 'https://example.com/naan.jpg',
      dietaryTags: ['vegetarian'],
      rating: 4.9,
    ),
    MenuItemDto(
      id: 'dish-gulab-jamun',
      tenantId: _tenantUuid,
      categoryId: 'c-desserts',
      name: 'Warm Gulab Jamun with Rabri',
      description: 'Golden khoya dumplings in saffron rose syrup.',
      price: 225,
      imageUrl: 'https://example.com/gulab-jamun.jpg',
      dietaryTags: ['vegetarian'],
      rating: 4.9,
    ),
  ];

  @override
  Future<TenantDto> getRestaurantProfile(String tenantId) async {
    if (shouldThrow) throw StateError(errorMessage);
    if (tenantId != 'saffron-spice' && tenantId != _tenantUuid) {
      throw StateError('Unknown tenant: $tenantId');
    }
    return _profile;
  }

  @override
  Future<List<CategoryDto>> getCategories(String tenantId) async {
    if (shouldThrow) throw StateError(errorMessage);
    return _categories;
  }

  @override
  Future<List<MenuItemDto>> getMenuItems(
    String tenantId, {
    String? categoryId,
    String? searchQuery,
  }) async {
    if (shouldThrow) throw StateError(errorMessage);
    var results = _items;
    if (categoryId != null && categoryId.isNotEmpty) {
      results = results.where((i) => i.categoryId == categoryId).toList();
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      results = results
          .where(
            (i) =>
                i.name.toLowerCase().contains(q) ||
                i.description.toLowerCase().contains(q),
          )
          .toList();
    }
    return results;
  }
}

class FakeOrderRemoteDataSource implements OrderRemoteDataSource {
  final Duration preparationDelay;
  final Duration servedDelay;
  bool shouldThrowOnOrder;
  bool shouldThrowOnServiceRequest;

  final Map<String, List<OrderDto>> _ordersByKey = {};
  final Map<String, StreamController<List<OrderDto>>> _orderControllers = {};
  final Map<String, List<ServiceRequestDto>> _requestsByKey = {};
  final Map<String, StreamController<List<ServiceRequestDto>>>
      _requestControllers = {};
  final List<Timer> _timers = [];
  int _idCounter = 0;

  FakeOrderRemoteDataSource({
    this.preparationDelay = Duration.zero,
    this.servedDelay = Duration.zero,
    this.shouldThrowOnOrder = false,
    this.shouldThrowOnServiceRequest = false,
  });

  String _key(String tenantId, String tableNumber) => '$tenantId::$tableNumber';

  List<OrderDto> _activeOrders(String key) => (_ordersByKey[key] ?? const [])
      .where((o) => o.status != 'paid' && o.status != 'cancelled')
      .toList();

  List<ServiceRequestDto> _activeRequests(String key) =>
      (_requestsByKey[key] ?? const [])
          .where((r) => r.status != 'cancelled')
          .toList();

  void _emitOrders(String key) {
    final controller = _orderControllers[key];
    if (controller != null && !controller.isClosed) {
      controller.add(List<OrderDto>.unmodifiable(_activeOrders(key)));
    }
  }

  void _emitRequests(String key) {
    final controller = _requestControllers[key];
    if (controller != null && !controller.isClosed) {
      controller
          .add(List<ServiceRequestDto>.unmodifiable(_activeRequests(key)));
    }
  }

  void simulateOrderStatusChange({
    required String tenantId,
    required String tableNumber,
    required String orderId,
    required String newStatus,
  }) {
    final key = _key(tenantId, tableNumber);
    final list = _ordersByKey[key];
    if (list == null) return;
    final idx = list.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      list[idx] = list[idx].copyWith(status: newStatus);
      _emitOrders(key);
    }
  }

  void simulateServiceRequestStatusChange({
    required String tenantId,
    required String tableNumber,
    required String requestId,
    required String newStatus,
  }) {
    final key = _key(tenantId, tableNumber);
    final list = _requestsByKey[key];
    if (list == null) return;
    final idx = list.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      final old = list[idx];
      list[idx] = ServiceRequestDto(
        id: old.id,
        tenantId: old.tenantId,
        tableNumber: old.tableNumber,
        guestUid: old.guestUid,
        type: old.type,
        reason: old.reason,
        status: newStatus,
        createdAt: old.createdAt,
      );
      _emitRequests(key);
    }
  }

  @override
  Future<OrderDto> placeOrder({
    required String tenantId,
    required String tableNumber,
    required List<OrderItemDto> items,
    required double totalAmount,
    required int roundNumber,
  }) async {
    if (shouldThrowOnOrder) {
      throw StateError('Failed to place order');
    }

    final key = _key(tenantId, tableNumber);
    final orderId = 'ord-${++_idCounter}';
    final dto = OrderDto(
      id: orderId,
      tenantId: tenantId,
      tableNumber: tableNumber,
      status: 'dispatched',
      totalAmount: totalAmount,
      roundNumber: roundNumber,
      createdAt: DateTime.now(),
      items: items
          .map((item) => item.copyWith(orderId: orderId))
          .toList(),
    );

    _ordersByKey.putIfAbsent(key, () => []).add(dto);
    _emitOrders(key);

    if (preparationDelay > Duration.zero) {
      _timers.add(Timer(preparationDelay, () {
        simulateOrderStatusChange(
          tenantId: tenantId,
          tableNumber: tableNumber,
          orderId: orderId,
          newStatus: 'inPreparation',
        );
        if (servedDelay > Duration.zero) {
          _timers.add(Timer(servedDelay, () {
            simulateOrderStatusChange(
              tenantId: tenantId,
              tableNumber: tableNumber,
              orderId: orderId,
              newStatus: 'served',
            );
          }));
        }
      }));
    }

    return dto;
  }

  @override
  Future<List<OrderDto>> getOrderHistory({
    required String tenantId,
    required String tableNumber,
  }) async {
    return List<OrderDto>.unmodifiable(
      _activeOrders(_key(tenantId, tableNumber)),
    );
  }

  @override
  Stream<List<OrderDto>> watchOrders({
    required String tenantId,
    required String tableNumber,
  }) {
    final key = _key(tenantId, tableNumber);
    final controller = _orderControllers.putIfAbsent(
      key,
      () => StreamController<List<OrderDto>>.broadcast(),
    );
    Future.microtask(() => _emitOrders(key));
    return controller.stream;
  }

  @override
  Future<ServiceRequestDto> sendServiceRequest({
    required String tenantId,
    required String tableNumber,
    required String type,
    String? reason,
  }) async {
    if (shouldThrowOnServiceRequest) {
      throw StateError('Failed to dispatch service request');
    }
    final key = _key(tenantId, tableNumber);
    final req = ServiceRequestDto(
      id: 'req-${++_idCounter}',
      tenantId: tenantId,
      tableNumber: tableNumber,
      type: type,
      reason: reason,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    _requestsByKey.putIfAbsent(key, () => []).insert(0, req);
    _emitRequests(key);
    return req;
  }

  @override
  Future<List<ServiceRequestDto>> getServiceRequests({
    required String tenantId,
    required String tableNumber,
  }) async {
    return List<ServiceRequestDto>.unmodifiable(
      _activeRequests(_key(tenantId, tableNumber)),
    );
  }

  @override
  Stream<List<ServiceRequestDto>> watchServiceRequests({
    required String tenantId,
    required String tableNumber,
  }) {
    final key = _key(tenantId, tableNumber);
    final controller = _requestControllers.putIfAbsent(
      key,
      () => StreamController<List<ServiceRequestDto>>.broadcast(),
    );
    Future.microtask(() => _emitRequests(key));
    return controller.stream;
  }

  @override
  Future<void> cancelServiceRequest({required String requestId}) async {
    if (shouldThrowOnServiceRequest) {
      throw StateError('Failed to cancel service request');
    }
    for (final entry in _requestsByKey.entries) {
      final idx = entry.value.indexWhere((r) => r.id == requestId);
      if (idx != -1) {
        final old = entry.value[idx];
        entry.value[idx] = ServiceRequestDto(
          id: old.id,
          tenantId: old.tenantId,
          tableNumber: old.tableNumber,
          guestUid: old.guestUid,
          type: old.type,
          reason: old.reason,
          status: 'cancelled',
          createdAt: old.createdAt,
        );
        _emitRequests(entry.key);
        break;
      }
    }
  }

  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    for (final c in _orderControllers.values) {
      c.close();
    }
    for (final c in _requestControllers.values) {
      c.close();
    }
  }
}
