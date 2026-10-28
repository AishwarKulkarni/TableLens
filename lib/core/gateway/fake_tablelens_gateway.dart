import 'dart:async';
import '../domain/models/venue.dart';
import '../domain/models/menu_category.dart';
import '../domain/models/dish.dart';
import '../domain/models/order.dart';
import '../domain/models/order_draft.dart';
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
  late final FakeStorageService storageService;

  FakeTableLensGateway({
    UserSession? initialUser,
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

    authService = FakeAuthVenueService(venues: venues, initialUser: initialUser);
    menuRepository = FakeMenuRepository(categories: categories, dishes: dishes);
    orderRepository = FakeOrderRepository();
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
  final Map<String, Order> _orders = {};
  final _activeOrdersController = StreamController<List<Order>>.broadcast();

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
    return _activeOrdersController.stream;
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
      );
      _emitActiveOrders(order.venueId);
    }
  }

  @override
  Future<List<Order>> getOrderHistory(
    String venueId, {
    int page = 1,
    int pageSize = 20,
    DateTime? startDate,
    DateTime? endDate,
    String? tableId,
  }) async {
    return _orders.values.where((o) => o.venueId == venueId).toList();
  }

  void _emitActiveOrders(String venueId) {
    final active = _orders.values
        .where((o) => o.venueId == venueId && o.status == OrderStatus.pending)
        .toList();
    _activeOrdersController.add(active);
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

