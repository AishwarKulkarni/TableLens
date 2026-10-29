import 'dart:async';
import 'dart:math';
import '../domain/models/venue.dart';
import '../domain/models/venue_theme.dart';
import '../domain/models/menu_category.dart';
import '../domain/models/dish.dart';
import '../domain/models/order.dart';
import '../domain/models/order_draft.dart';
import '../domain/models/restaurant_table.dart';
import '../domain/models/user_session.dart';
import '../utils/menu_pricing.dart';
import '../utils/table_url_service.dart';
import 'tablelens_gateway.dart';

/// In-memory fake implementation of [TableLensGateway] for testing and offline development.
class FakeTableLensGateway implements TableLensGateway {
  @override
  late final FakeAuthVenueService authService;

  @override
  late final FakeMenuRepository menuRepository;

  @override
  late final FakeOrderRepository orderRepository;

  @override
  late final FakeTableRepository tableRepository;

  @override
  late final FakeStorageService storageService;

  FakeTableLensGateway({
    UserSession? initialUser,
    FakeOrderRepository? orderRepo,
    FakeTableRepository? tableRepo,
  }) {
    // Seed initial entities
    final venues = <String, Venue>{
      'v-demo-kitchen': Venue(
        id: 'v-demo-kitchen',
        name: 'Demo Kitchen',
        slug: 'demo-kitchen',
        primaryColor: '#FF5722',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
    };

    final categories = <String, MenuCategory>{
      'cat-starters': const MenuCategory(
        id: 'cat-starters',
        venueId: 'v-demo-kitchen',
        name: 'Starters',
        sortOrder: 10,
      ),
      'cat-mains': const MenuCategory(
        id: 'cat-mains',
        venueId: 'v-demo-kitchen',
        name: 'Mains',
        sortOrder: 20,
      ),
    };

    final dishes = <String, Dish>{
      'dish-1': const Dish(
        id: 'dish-1',
        venueId: 'v-demo-kitchen',
        categoryId: 'cat-starters',
        name: 'Crispy Truffle Fries',
        description: 'Hand-cut fries tossed with white truffle oil and parmesan.',
        priceInPaise: 25000,
        isAvailable: true,
        modelGlbPath: 'v-demo-kitchen/dish-1.glb',
        photoPath: 'v-demo-kitchen/dish-1.jpg',
        sortOrder: 10,
      ),
      'dish-2': const Dish(
        id: 'dish-2',
        venueId: 'v-demo-kitchen',
        categoryId: 'cat-mains',
        name: 'Classic Smash Burger',
        description: 'Double beef patty, aged cheddar, pickles, house burger sauce.',
        priceInPaise: 42000,
        isAvailable: true,
        modelGlbPath: 'v-demo-kitchen/dish-2.glb',
        photoPath: 'v-demo-kitchen/dish-2.jpg',
        sortOrder: 10,
      ),
    };

    final tables = <String, RestaurantTable>{
      'tbl-1': RestaurantTable(
        id: 'tbl-1',
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
      'tbl-2': RestaurantTable(
        id: 'tbl-2',
        venueId: 'v-demo-kitchen',
        tableNumber: 2,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
      'tbl-3': RestaurantTable(
        id: 'tbl-3',
        venueId: 'v-demo-kitchen',
        tableNumber: 3,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
    };

    final initialOrders = <String, Order>{
      'ord-seed-1': Order(
        id: 'ord-seed-1',
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        status: OrderStatus.pending,
        submittedAt: DateTime.now().subtract(const Duration(minutes: 10)),
        items: const [
          OrderItemSnapshot(
            id: 'li-seed-1',
            orderId: 'ord-seed-1',
            dishId: 'dish-1',
            dishNameSnapshot: 'Crispy Truffle Fries',
            dishPriceSnapshot: 25000,
            quantity: 1,
          ),
        ],
      ),
    };

    authService = FakeAuthVenueService(venues: venues, initialUser: initialUser);
    menuRepository = FakeMenuRepository(categories: categories, dishes: dishes);
    orderRepository = orderRepo ?? FakeOrderRepository(initialOrders: initialOrders);
    tableRepository = tableRepo ?? FakeTableRepository(tables: tables, orderRepo: orderRepository);
    storageService = FakeStorageService();
  }
}

class FakeAuthVenueService implements AuthVenueService {
  final Map<String, Venue> _venues;
  UserSession? _currentUser;
  final _authStreamController = StreamController<UserSession?>.broadcast();

  FakeAuthVenueService({
    required Map<String, Venue> venues,
    UserSession? initialUser,
  })  : _venues = venues,
        _currentUser = initialUser;

  @override
  UserSession? get currentUser => _currentUser;

  @override
  String? get currentVenueId => _currentUser?.venueId;

  @override
  Stream<UserSession?> get authStateChanges => _authStreamController.stream;

  @override
  Future<AuthResult> signIn({required String email, required String password}) async {
    if (password == 'wrongpassword' || email == 'invalid@test.com') {
      return const AuthResult.failure('Invalid email or password');
    }

    if (email == 'owner@demokitchen.com' && password == 'password123') {
      _currentUser = const UserSession(
        id: 'user-demo-owner',
        email: 'owner@demokitchen.com',
        venueId: 'v-demo-kitchen',
      );
      _authStreamController.add(_currentUser);
      return AuthResult.success(_currentUser);
    }

    _currentUser = UserSession(
      id: 'user-${email.hashCode}',
      email: email,
      venueId: null,
    );
    _authStreamController.add(_currentUser);
    return AuthResult.success(_currentUser);
  }

  @override
  Future<AuthResult> signUp({required String email, required String password}) async {
    _currentUser = UserSession(
      id: 'user-${email.hashCode}',
      email: email,
      venueId: null, // Triggers onboarding flow
    );
    _authStreamController.add(_currentUser);
    return AuthResult.success(_currentUser);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authStreamController.add(null);
  }

  @override
  Future<Venue> createVenueAndClaimSlug({required String name, required String slug}) async {
    if (!TableUrlService.isValidVenueSlug(slug)) {
      throw ArgumentError.value(slug, 'slug', 'Invalid venue slug format');
    }

    final slugTaken = _venues.values.any((v) => v.slug == slug);
    if (slugTaken) {
      throw ArgumentError.value(slug, 'slug', 'Venue slug is already claimed');
    }

    final newVenue = Venue(
      id: 'v-$slug',
      name: name,
      slug: slug,
      primaryColor: '#FF5722',
      createdAt: DateTime.now(),
    );
    _venues[newVenue.id] = newVenue;

    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(venueId: newVenue.id);
      _authStreamController.add(_currentUser);
    }

    return newVenue;
  }

  @override
  Future<Venue?> getCurrentVenue() async {
    final venueId = currentVenueId;
    if (venueId == null) return null;
    return _venues[venueId];
  }

  @override
  Future<Venue> updateVenueSettings({
    required String venueId,
    required String name,
    String? primaryColor,
    String? logoPath,
  }) async {
    final existing = _venues[venueId];
    if (existing == null) {
      throw StateError('Venue not found: $venueId');
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Venue name cannot be empty');
    }

    if (primaryColor != null && !VenueTheme.isValidHex(primaryColor)) {
      throw ArgumentError.value(primaryColor, 'primaryColor', 'Invalid primary color hex code');
    }

    final updated = existing.copyWith(
      name: trimmedName,
      primaryColor: primaryColor ?? existing.primaryColor,
      logoPath: logoPath,
      clearLogo: logoPath == null,
    );
    _venues[venueId] = updated;
    return updated;
  }

  @override
  Future<Venue?> getVenueBySlug(String slug) async {
    return _venues.values.cast<Venue?>().firstWhere(
      (v) => v?.slug == slug,
      orElse: () => null,
    );
  }
}

class FakeMenuRepository implements MenuRepository {
  final Map<String, MenuCategory> _categories;
  final Map<String, Dish> _dishes;

  FakeMenuRepository({
    required Map<String, MenuCategory> categories,
    required Map<String, Dish> dishes,
  })  : _categories = categories,
        _dishes = dishes;

  @override
  Future<List<MenuCategory>> getCategories(String venueId) async {
    final list = _categories.values.where((c) => c.venueId == venueId).toList();
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  @override
  Future<List<Dish>> getDishes(String venueId, {String? categoryId}) async {
    var list = _dishes.values.where((d) => d.venueId == venueId);
    if (categoryId != null) {
      list = list.where((d) => d.categoryId == categoryId);
    }
    final result = list.toList();
    result.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return result;
  }

  @override
  Future<MenuCategory> saveCategory(MenuCategory category) async {
    _categories[category.id] = category;
    return category;
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    final hasDishes = _dishes.values.any((d) => d.categoryId == categoryId);
    if (hasDishes) {
      throw StateError('Cannot delete non-empty category. Remove or reassign dishes first.');
    }
    _categories.remove(categoryId);
  }

  @override
  Future<void> reorderCategories(String venueId, List<String> categoryIds) async {
    final gaps = MenuPricing.computeGapSortOrders(categoryIds.length);
    for (int i = 0; i < categoryIds.length; i++) {
      final id = categoryIds[i];
      final cat = _categories[id];
      if (cat != null) {
        _categories[id] = cat.copyWith(sortOrder: gaps[i]);
      }
    }
  }

  @override
  Future<Dish> saveDish(Dish dish) async {
    _dishes[dish.id] = dish;
    return dish;
  }

  @override
  Future<void> deleteDish(String dishId) async {
    _dishes.remove(dishId);
  }

  @override
  Future<void> toggleDishAvailability({required String dishId, required bool isAvailable}) async {
    final dish = _dishes[dishId];
    if (dish != null) {
      _dishes[dishId] = dish.copyWith(isAvailable: isAvailable);
    }
  }
}

class FakeOrderRepository implements OrderRepository {
  final Map<String, Order> _orders;
  final _activeOrdersController = StreamController<List<Order>>.broadcast();

  FakeOrderRepository({Map<String, Order>? initialOrders})
      : _orders = initialOrders != null ? Map.of(initialOrders) : {};

  Map<String, Order> get allOrders => Map.unmodifiable(_orders);

  bool hasOrdersForTable({required String venueId, required int tableNumber}) {
    return _orders.values.any((o) => o.venueId == venueId && o.tableNumber == tableNumber);
  }

  @override
  Future<OrderSubmissionResult> submitOrder(OrderDraft draft) async {
    final orderId = 'ord-${DateTime.now().millisecondsSinceEpoch}';
    final lineItems = draft.items.map((item) {
      return OrderItemSnapshot(
        id: 'li-${item.dish.id}-${DateTime.now().microsecondsSinceEpoch}',
        orderId: orderId,
        dishId: item.dish.id,
        dishNameSnapshot: item.dish.name,
        dishPriceSnapshot: item.dish.priceInPaise,
        quantity: item.quantity,
        specialRequest: item.specialRequest,
      );
    }).toList();

    final order = Order(
      id: orderId,
      venueId: draft.venueId,
      tableNumber: draft.tableNumber,
      tableId: draft.tableId,
      status: OrderStatus.pending,
      submittedAt: DateTime.now(),
      items: lineItems,
    );

    _orders[orderId] = order;
    _emitActiveOrders(draft.venueId);

    return OrderSubmissionResult(orderId: orderId, order: order);
  }

  @override
  Future<Order?> getOrderByToken(String orderId) async {
    return _orders[orderId];
  }

  @override
  Stream<List<Order>> watchActiveOrders(String venueId) {
    late StreamController<List<Order>> controller;
    StreamSubscription<List<Order>>? sub;

    controller = StreamController<List<Order>>.broadcast(
      onListen: () {
        scheduleMicrotask(() {
          if (!controller.isClosed) {
            final active = _orders.values
                .where((o) => o.venueId == venueId && o.status == OrderStatus.pending)
                .toList();
            controller.add(active);
          }
        });
        sub = _activeOrdersController.stream.listen(
          (orders) {
            final activeForVenue = _orders.values
                .where((o) => o.venueId == venueId && o.status == OrderStatus.pending)
                .toList();
            controller.add(activeForVenue);
          },
          onError: controller.addError,
        );
      },
      onCancel: () {
        sub?.cancel();
      },
    );

    return controller.stream;
  }

  @override
  Future<void> markOrderDone(String orderId) async {
    final order = _orders[orderId];
    if (order != null) {
      _orders[orderId] = order.copyWith(
        status: OrderStatus.done,
        completedAt: DateTime.now(),
      );
      _emitActiveOrders(order.venueId);
    }
  }

  @override
  Future<void> recallOrder(String orderId) async {
    final order = _orders[orderId];
    if (order != null) {
      _orders[orderId] = order.copyWith(
        status: OrderStatus.pending,
        completedAt: null,
        clearCompletedAt: true,
      );
      _emitActiveOrders(order.venueId);
    }
  }

  Iterable<Order> _filterOrders(
    String venueId, {
    DateTime? startDate,
    DateTime? endDate,
    String? tableId,
    OrderStatus? status,
  }) {
    var list = _orders.values.where((o) => o.venueId == venueId);
    if (tableId != null && tableId.isNotEmpty) {
      list = list.where((o) =>
          o.tableId == tableId ||
          o.tableNumber.toString() == tableId ||
          (tableId.startsWith('tbl-') &&
              o.tableNumber.toString() == tableId.replaceAll('tbl-', '')));
    }
    if (status != null) {
      list = list.where((o) => o.status == status);
    }
    if (startDate != null) {
      list = list.where((o) =>
          o.submittedAt.isAfter(startDate) ||
          o.submittedAt.isAtSameMomentAs(startDate));
    }
    if (endDate != null) {
      list = list.where((o) =>
          o.submittedAt.isBefore(endDate) ||
          o.submittedAt.isAtSameMomentAs(endDate));
    }
    return list;
  }

  @override
  Future<int> getOrderHistoryCount(
    String venueId, {
    DateTime? startDate,
    DateTime? endDate,
    String? tableId,
    OrderStatus? status,
  }) async {
    return _filterOrders(
      venueId,
      startDate: startDate,
      endDate: endDate,
      tableId: tableId,
      status: status,
    ).length;
  }

  @override
  Future<List<Order>> getOrderHistory(
    String venueId, {
    int page = 1,
    int pageSize = 20,
    DateTime? startDate,
    DateTime? endDate,
    String? tableId,
    OrderStatus? status,
  }) async {
    final list = _filterOrders(
      venueId,
      startDate: startDate,
      endDate: endDate,
      tableId: tableId,
      status: status,
    ).toList();
    list.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    if (pageSize <= 0) return list;
    final startIndex = (page - 1) * pageSize;
    if (startIndex >= list.length) return [];
    return list.skip(startIndex).take(pageSize).toList();
  }

  void _emitActiveOrders(String venueId) {
    final active = _orders.values
        .where((o) => o.venueId == venueId && o.status == OrderStatus.pending)
        .toList();
    _activeOrdersController.add(active);
  }
}

class FakeTableRepository implements TableRepository {
  final Map<String, RestaurantTable> _tables;
  final FakeOrderRepository _orderRepo;

  FakeTableRepository({
    required Map<String, RestaurantTable> tables,
    required FakeOrderRepository orderRepo,
  })  : _tables = tables,
        _orderRepo = orderRepo;

  @override
  Future<List<RestaurantTable>> getTables(String venueId) async {
    final list = _tables.values.where((t) => t.venueId == venueId).toList();
    list.sort((a, b) => a.tableNumber.compareTo(b.tableNumber));
    return list;
  }

  @override
  Future<int> getNextTableNumber(String venueId) async {
    final tables = _tables.values.where((t) => t.venueId == venueId);
    if (tables.isEmpty) return 1;
    final maxNum = tables.map((t) => t.tableNumber).reduce(max);
    return maxNum + 1;
  }

  @override
  Future<RestaurantTable> createTable({
    required String venueId,
    required int tableNumber,
  }) async {
    if (tableNumber < 1) {
      throw ArgumentError.value(tableNumber, 'tableNumber', 'Table number must be at least 1.');
    }

    final exists = _tables.values.any((t) => t.venueId == venueId && t.tableNumber == tableNumber);
    if (exists) {
      throw StateError('Table $tableNumber already exists for this venue.');
    }

    final table = RestaurantTable(
      id: 'tbl-${DateTime.now().microsecondsSinceEpoch}',
      venueId: venueId,
      tableNumber: tableNumber,
      createdAt: DateTime.now(),
    );
    _tables[table.id] = table;
    return table;
  }

  @override
  Future<bool> hasOrderHistory(String tableId) async {
    final table = _tables[tableId];
    if (table == null) return false;
    return _orderRepo.hasOrdersForTable(
      venueId: table.venueId,
      tableNumber: table.tableNumber,
    );
  }

  @override
  Future<void> deleteTable(String tableId) async {
    final hasOrders = await hasOrderHistory(tableId);
    if (hasOrders) {
      throw StateError('Cannot delete table with order history (ON DELETE RESTRICT).');
    }
    _tables.remove(tableId);
  }

  @override
  Future<RestaurantTable?> getTableByNumber({
    required String venueId,
    required int tableNumber,
  }) async {
    return _tables.values.cast<RestaurantTable?>().firstWhere(
      (t) => t?.venueId == venueId && t?.tableNumber == tableNumber,
      orElse: () => null,
    );
  }
}

class FakeStorageService implements StorageService {
  final Map<String, List<int>> _storage = {};

  @override
  Future<String> uploadDishAsset({
    required String venueId,
    required String dishId,
    required List<int> bytes,
    required String extension,
    String bucket = 'dish-models',
  }) async {
    final path = '$venueId/$dishId.$extension';
    _storage['$bucket/$path'] = bytes;
    return path;
  }

  @override
  Future<String> uploadVenueAsset({
    required String venueId,
    required String fileName,
    required List<int> bytes,
  }) async {
    final path = '$venueId/$fileName';
    _storage['venue-assets/$path'] = bytes;
    return path;
  }

  @override
  String getAssetPublicUrl({
    required String bucket,
    required String path,
  }) {
    return 'https://storage.tablelens.app/$bucket/$path';
  }

  @override
  Future<void> deleteAsset({
    required String bucket,
    required String path,
  }) async {
    _storage.remove('$bucket/$path');
  }
}

