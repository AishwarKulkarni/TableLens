import 'dart:async';

import 'package:table_lens/data/datasources/menu_remote_data_source.dart';
import 'package:table_lens/data/datasources/order_remote_data_source.dart';
import 'package:table_lens/data/datasources/staff_remote_data_source.dart';
import 'package:table_lens/data/dtos/dtos.dart';

class FakeMenuRemoteDataSource implements MenuRemoteDataSource {
  final bool shouldThrow;
  final String errorMessage;
  final Set<String> unavailableItemIds;

  FakeMenuRemoteDataSource({
    this.shouldThrow = false,
    this.errorMessage = 'Supabase connection failed',
    this.unavailableItemIds = const {},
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
      modifierGroups: [
        ModifierGroupDto(
          id: 'mg-bc-spice',
          tenantId: _tenantUuid,
          menuItemId: 'dish-butter-chicken',
          name: 'Spice Level',
          selectionType: 'single',
          isRequired: true,
          minSelections: 1,
          maxSelections: 1,
          sortOrder: 1,
          options: [
            ModifierOptionDto(
              id: 'mo-bc-mild',
              groupId: 'mg-bc-spice',
              name: 'Mild',
              priceDelta: 0,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-bc-classic',
              groupId: 'mg-bc-spice',
              name: 'Classic',
              priceDelta: 0,
              isDefault: true,
              sortOrder: 2,
            ),
            ModifierOptionDto(
              id: 'mo-bc-extra-spicy',
              groupId: 'mg-bc-spice',
              name: 'Extra Spicy',
              priceDelta: 0,
              sortOrder: 3,
            ),
          ],
        ),
        ModifierGroupDto(
          id: 'mg-bc-portion',
          tenantId: _tenantUuid,
          menuItemId: 'dish-butter-chicken',
          name: 'Portion Size',
          selectionType: 'single',
          isRequired: true,
          minSelections: 1,
          maxSelections: 1,
          sortOrder: 2,
          options: [
            ModifierOptionDto(
              id: 'mo-bc-regular',
              groupId: 'mg-bc-portion',
              name: 'Regular',
              priceDelta: 0,
              isDefault: true,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-bc-family',
              groupId: 'mg-bc-portion',
              name: 'Family Bowl',
              priceDelta: 180,
              sortOrder: 2,
            ),
          ],
        ),
        ModifierGroupDto(
          id: 'mg-bc-addons',
          tenantId: _tenantUuid,
          menuItemId: 'dish-butter-chicken',
          name: 'Add-Ons',
          selectionType: 'multiple',
          isRequired: false,
          minSelections: 0,
          maxSelections: 2,
          sortOrder: 3,
          options: [
            ModifierOptionDto(
              id: 'mo-bc-gravy',
              groupId: 'mg-bc-addons',
              name: 'Extra Makhani Gravy',
              priceDelta: 60,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-bc-butter',
              groupId: 'mg-bc-addons',
              name: 'Cultured White Butter',
              priceDelta: 40,
              sortOrder: 2,
            ),
          ],
        ),
      ],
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
      modifierGroups: [
        ModifierGroupDto(
          id: 'mg-pt-spice',
          tenantId: _tenantUuid,
          menuItemId: 'dish-paneer-tikka',
          name: 'Spice Level',
          selectionType: 'single',
          isRequired: true,
          minSelections: 1,
          maxSelections: 1,
          sortOrder: 1,
          options: [
            ModifierOptionDto(
              id: 'mo-pt-mild',
              groupId: 'mg-pt-spice',
              name: 'Mild',
              priceDelta: 0,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-pt-classic',
              groupId: 'mg-pt-spice',
              name: 'Classic',
              priceDelta: 0,
              isDefault: true,
              sortOrder: 2,
            ),
            ModifierOptionDto(
              id: 'mo-pt-extra-spicy',
              groupId: 'mg-pt-spice',
              name: 'Extra Spicy',
              priceDelta: 0,
              sortOrder: 3,
            ),
          ],
        ),
        ModifierGroupDto(
          id: 'mg-pt-addons',
          tenantId: _tenantUuid,
          menuItemId: 'dish-paneer-tikka',
          name: 'Add-Ons',
          selectionType: 'multiple',
          isRequired: false,
          minSelections: 0,
          maxSelections: 2,
          sortOrder: 2,
          options: [
            ModifierOptionDto(
              id: 'mo-pt-chutney',
              groupId: 'mg-pt-addons',
              name: 'Extra Mint Chutney',
              priceDelta: 30,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-pt-peppers',
              groupId: 'mg-pt-addons',
              name: 'Charred Bell Peppers',
              priceDelta: 40,
              sortOrder: 2,
            ),
          ],
        ),
      ],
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
      modifierGroups: [
        ModifierGroupDto(
          id: 'mg-hb-spice',
          tenantId: _tenantUuid,
          menuItemId: 'dish-hyderabadi-biryani',
          name: 'Spice Level',
          selectionType: 'single',
          isRequired: true,
          minSelections: 1,
          maxSelections: 1,
          sortOrder: 1,
          options: [
            ModifierOptionDto(
              id: 'mo-hb-mild',
              groupId: 'mg-hb-spice',
              name: 'Mild',
              priceDelta: 0,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-hb-classic',
              groupId: 'mg-hb-spice',
              name: 'Classic',
              priceDelta: 0,
              isDefault: true,
              sortOrder: 2,
            ),
            ModifierOptionDto(
              id: 'mo-hb-extra-spicy',
              groupId: 'mg-hb-spice',
              name: 'Extra Spicy',
              priceDelta: 0,
              sortOrder: 3,
            ),
          ],
        ),
        ModifierGroupDto(
          id: 'mg-hb-portion',
          tenantId: _tenantUuid,
          menuItemId: 'dish-hyderabadi-biryani',
          name: 'Portion Size',
          selectionType: 'single',
          isRequired: true,
          minSelections: 1,
          maxSelections: 1,
          sortOrder: 2,
          options: [
            ModifierOptionDto(
              id: 'mo-hb-single',
              groupId: 'mg-hb-portion',
              name: 'Single Handi',
              priceDelta: 0,
              isDefault: true,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-hb-royal',
              groupId: 'mg-hb-portion',
              name: 'Royal Handi (Serves 2)',
              priceDelta: 240,
              sortOrder: 2,
            ),
          ],
        ),
        ModifierGroupDto(
          id: 'mg-hb-accompaniments',
          tenantId: _tenantUuid,
          menuItemId: 'dish-hyderabadi-biryani',
          name: 'Accompaniments',
          selectionType: 'multiple',
          isRequired: false,
          minSelections: 0,
          maxSelections: 2,
          sortOrder: 3,
          options: [
            ModifierOptionDto(
              id: 'mo-hb-raita',
              groupId: 'mg-hb-accompaniments',
              name: 'Extra Burani Raita',
              priceDelta: 45,
              sortOrder: 1,
            ),
            ModifierOptionDto(
              id: 'mo-hb-salan',
              groupId: 'mg-hb-accompaniments',
              name: 'Mirchi Ka Salan',
              priceDelta: 55,
              sortOrder: 2,
            ),
          ],
        ),
      ],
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

  MenuItemDto? findItemById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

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
    var results = _items
        .where((i) => i.isAvailable && !unavailableItemIds.contains(i.id))
        .toList();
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
  final FakeMenuRemoteDataSource? menuDataSource;
  bool shouldThrowOnOrder;
  bool shouldThrowOnServiceRequest;

  final Map<String, List<OrderDto>> _ordersByKey = {};
  final Map<String, StreamController<List<OrderDto>>> _orderControllers = {};
  final Map<String, List<ServiceRequestDto>> _requestsByKey = {};
  final Map<String, StreamController<List<ServiceRequestDto>>>
      _requestControllers = {};
  final List<Timer> _timers = [];
  int _idCounter = 0;

  final List<void Function(String tenantId)> _tenantChangeListeners = [];

  FakeOrderRemoteDataSource({
    this.preparationDelay = Duration.zero,
    this.servedDelay = Duration.zero,
    this.menuDataSource,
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

  void _notifyTenantListeners(String tenantId) {
    for (final listener in _tenantChangeListeners) {
      listener(tenantId);
    }
  }

  void _emitOrders(String key) {
    final controller = _orderControllers[key];
    if (controller != null && !controller.isClosed) {
      controller.add(List<OrderDto>.unmodifiable(_activeOrders(key)));
    }
    final tenantId = key.split('::').first;
    _notifyTenantListeners(tenantId);
  }

  void _emitRequests(String key) {
    final controller = _requestControllers[key];
    if (controller != null && !controller.isClosed) {
      controller
          .add(List<ServiceRequestDto>.unmodifiable(_activeRequests(key)));
    }
    final tenantId = key.split('::').first;
    _notifyTenantListeners(tenantId);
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
    double totalAmount = 0,
    required int roundNumber,
  }) async {
    if (shouldThrowOnOrder) {
      throw StateError('Failed to place order');
    }
    if (items.isEmpty) {
      throw StateError('Order must include at least one dish.');
    }

    final key = _key(tenantId, tableNumber);
    final orderId = 'ord-${++_idCounter}';
    final validatedItems = <OrderItemDto>[];
    var authoritativeTotal = 0.0;

    for (final item in items) {
      if (item.quantity < 1 || item.quantity > 99) {
        throw StateError('Invalid quantity for order item.');
      }

      final seenOptionIds = <String>{};
      for (final modifier in item.selectedModifiers) {
        if (!seenOptionIds.add(modifier.optionId)) {
          throw StateError('Duplicate modifier option selected.');
        }
      }

      var resolvedUnitPrice = item.unitPrice;
      var resolvedName = item.itemName;
      var resolvedModifiers = item.selectedModifiers;

      if (menuDataSource != null) {
        final menuItem = item.menuItemId == null
            ? null
            : menuDataSource!.findItemById(item.menuItemId!);
        if (menuItem == null ||
            !menuItem.isAvailable ||
            menuDataSource!.unavailableItemIds.contains(menuItem.id)) {
          throw StateError('Dish "${item.itemName}" is currently unavailable.');
        }

        resolvedName = menuItem.name;
        final optionLookup = <String, (ModifierGroupDto, ModifierOptionDto)>{};
        for (final group in menuItem.modifierGroups) {
          for (final option in group.options) {
            optionLookup[option.id] = (group, option);
          }
        }

        final selectedByGroup = <String, List<ModifierOptionDto>>{};
        for (final selected in item.selectedModifiers) {
          final match = optionLookup[selected.optionId];
          if (match == null || !match.$2.isAvailable) {
            throw StateError('Selected modifier option is unavailable.');
          }
          selectedByGroup.putIfAbsent(match.$1.id, () => []).add(match.$2);
        }

        for (final group in menuItem.modifierGroups) {
          final selectedForGroup = selectedByGroup[group.id] ?? const [];
          final requiredMin =
              group.minSelections > 1 ? group.minSelections : 1;
          if (group.isRequired && selectedForGroup.length < requiredMin) {
            throw StateError(
              'Required modifier "${group.name}" must be selected for "${menuItem.name}".',
            );
          }
          if (group.selectionType == 'single' && selectedForGroup.length > 1) {
            throw StateError(
              'Only one option may be selected for "${group.name}".',
            );
          }
          if (group.maxSelections != null &&
              selectedForGroup.length > group.maxSelections!) {
            throw StateError(
              'Too many options selected for "${group.name}".',
            );
          }
        }

        final authoritativeModifiers = <SelectedModifierDto>[];
        var modifierDelta = 0.0;
        for (final group in menuItem.modifierGroups) {
          final selectedIdsForGroup = (selectedByGroup[group.id] ?? const [])
              .map((o) => o.id)
              .toSet();
          for (final option in group.options) {
            if (selectedIdsForGroup.contains(option.id)) {
              modifierDelta += option.priceDelta;
              authoritativeModifiers.add(
                SelectedModifierDto(
                  groupId: group.id,
                  groupName: group.name,
                  optionId: option.id,
                  optionName: option.name,
                  priceDelta: option.priceDelta,
                ),
              );
            }
          }
        }

        resolvedModifiers = authoritativeModifiers;
        resolvedUnitPrice = menuItem.price + modifierDelta;
      }

      if (resolvedUnitPrice < 0) {
        throw StateError('Invalid unit price for order item.');
      }

      authoritativeTotal += resolvedUnitPrice * item.quantity;
      validatedItems.add(
        item.copyWith(
          orderId: orderId,
          itemName: resolvedName,
          unitPrice: resolvedUnitPrice,
          selectedModifiers: resolvedModifiers,
        ),
      );
    }

    final dto = OrderDto(
      id: orderId,
      tenantId: tenantId,
      tableNumber: tableNumber,
      status: 'dispatched',
      totalAmount: authoritativeTotal,
      roundNumber: roundNumber,
      createdAt: DateTime.now(),
      items: validatedItems,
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
        if (old.status != 'pending') {
          throw StateError('Only pending service requests can be cancelled.');
        }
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
        return;
      }
    }
    throw StateError('Only pending service requests can be cancelled.');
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

class _SeededStaffCredential {
  final String password;
  final StaffUserDto user;

  const _SeededStaffCredential({
    required this.password,
    required this.user,
  });
}

class FakeStaffRemoteDataSource implements StaffRemoteDataSource {
  static const defaultTenantUuid = '11111111-1111-4111-8111-000000000001';
  static const defaultTenantSlug = 'saffron-spice';

  final FakeOrderRemoteDataSource? _orderDataSource;
  bool shouldThrowOnAuth;
  bool shouldThrowOnMutation;
  bool shouldThrowOnStream;
  String? lastSignUpEmail;

  final Map<String, _SeededStaffCredential> _credentials = {};
  StaffUserDto? _currentUser;

  final List<OrderDto> _orders = [];
  final List<ServiceRequestDto> _serviceRequests = [];
  final Map<String, StreamController<List<OrderDto>>> _orderControllers = {};
  final Map<String, StreamController<List<ServiceRequestDto>>>
      _requestControllers = {};

  FakeStaffRemoteDataSource({
    this._orderDataSource,
    this.shouldThrowOnAuth = false,
    this.shouldThrowOnMutation = false,
    this.shouldThrowOnStream = false,
    bool seedDefaultStaff = true,
  }) {
    if (seedDefaultStaff) {
      seedStaffUser(
        email: 'chef@saffronspice.in',
        password: 'password123',
        displayName: 'Chef Aarav',
        role: 'manager',
      );
    }
    _orderDataSource?._tenantChangeListeners.add(_onGuestOrderSourceChanged);
  }

  void _onGuestOrderSourceChanged(String tenantId) {
    _emitOrdersForTenant(_normalizeTenantKey(tenantId));
    _emitRequestsForTenant(_normalizeTenantKey(tenantId));
  }

  String _normalizeTenantKey(String tenantId) {
    final trimmed = tenantId.trim();
    if (trimmed.isEmpty ||
        trimmed == defaultTenantUuid ||
        trimmed == defaultTenantSlug) {
      return defaultTenantSlug;
    }
    return trimmed;
  }

  bool _matchesTenant(String a, String b) =>
      _normalizeTenantKey(a) == _normalizeTenantKey(b);

  void seedStaffUser({
    required String email,
    required String password,
    String id = 'staff-1',
    String userId = 'auth-staff-1',
    String tenantId = defaultTenantUuid,
    String tenantSlug = defaultTenantSlug,
    String role = 'manager',
    String displayName = 'Chef Aarav',
    bool isActive = true,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    _credentials[normalizedEmail] = _SeededStaffCredential(
      password: password,
      user: StaffUserDto(
        id: id,
        userId: userId,
        tenantId: tenantId,
        tenantSlug: tenantSlug,
        role: role,
        displayName: displayName,
        email: email.trim(),
        isActive: isActive,
      ),
    );
  }

  void seedCurrentUser(StaffUserDto? user) {
    _currentUser = user;
  }

  void seedOrder(OrderDto order) {
    final orderDs = _orderDataSource;
    if (orderDs != null) {
      final key = orderDs._key(order.tenantId, order.tableNumber);
      final list = orderDs._ordersByKey.putIfAbsent(key, () => []);
      final idx = list.indexWhere((o) => o.id == order.id);
      if (idx != -1) {
        list[idx] = order;
      } else {
        list.add(order);
      }
      orderDs._emitOrders(key);
      return;
    }

    final idx = _orders.indexWhere((o) => o.id == order.id);
    if (idx != -1) {
      _orders[idx] = order;
    } else {
      _orders.add(order);
    }
    _emitOrdersForTenant(_normalizeTenantKey(order.tenantId));
  }

  void seedServiceRequest(ServiceRequestDto request) {
    final orderDs = _orderDataSource;
    if (orderDs != null) {
      final key = orderDs._key(request.tenantId, request.tableNumber);
      final list = orderDs._requestsByKey.putIfAbsent(key, () => []);
      final idx = list.indexWhere((r) => r.id == request.id);
      if (idx != -1) {
        list[idx] = request;
      } else {
        list.insert(0, request);
      }
      orderDs._emitRequests(key);
      return;
    }

    final idx = _serviceRequests.indexWhere((r) => r.id == request.id);
    if (idx != -1) {
      _serviceRequests[idx] = request;
    } else {
      _serviceRequests.insert(0, request);
    }
    _emitRequestsForTenant(_normalizeTenantKey(request.tenantId));
  }

  List<OrderDto> _activeOrdersForTenant(String tenantKey) {
    final orderDs = _orderDataSource;
    final source = orderDs != null
        ? orderDs._ordersByKey.values.expand((e) => e)
        : _orders;
    final filtered = source
        .where(
          (o) =>
              _matchesTenant(o.tenantId, tenantKey) &&
              o.status != 'paid' &&
              o.status != 'cancelled',
        )
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return List<OrderDto>.unmodifiable(filtered);
  }

  List<ServiceRequestDto> _activeRequestsForTenant(String tenantKey) {
    final orderDs = _orderDataSource;
    final source = orderDs != null
        ? orderDs._requestsByKey.values.expand((e) => e)
        : _serviceRequests;
    final filtered = source
        .where(
          (r) =>
              _matchesTenant(r.tenantId, tenantKey) &&
              (r.status == 'pending' || r.status == 'acknowledged'),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<ServiceRequestDto>.unmodifiable(filtered);
  }

  void _emitOrdersForTenant(String tenantKey) {
    final controller = _orderControllers[tenantKey];
    if (controller != null && !controller.isClosed) {
      controller.add(_activeOrdersForTenant(tenantKey));
    }
  }

  void _emitRequestsForTenant(String tenantKey) {
    final controller = _requestControllers[tenantKey];
    if (controller != null && !controller.isClosed) {
      controller.add(_activeRequestsForTenant(tenantKey));
    }
  }

  @override
  Future<StaffUserDto?> restoreSession({String? tenantId}) async {
    if (shouldThrowOnAuth) {
      throw StateError('Failed to restore staff session.');
    }
    final user = _currentUser;
    if (user == null || !user.isActive) {
      return null;
    }
    if (tenantId != null &&
        tenantId.trim().isNotEmpty &&
        !_matchesTenant(user.tenantId, tenantId) &&
        !_matchesTenant(user.tenantSlug, tenantId)) {
      return null;
    }
    return user;
  }

  @override
  Future<StaffUserDto> signIn({
    required String email,
    required String password,
    String? tenantId,
  }) async {
    if (shouldThrowOnAuth) {
      throw StateError('Authentication service unavailable.');
    }
    final credential = _credentials[email.trim().toLowerCase()];
    if (credential == null || credential.password != password) {
      throw StateError('Invalid login credentials.');
    }
    if (!credential.user.isActive) {
      throw StateError('Account is not authorized for staff access.');
    }
    if (tenantId != null &&
        tenantId.trim().isNotEmpty &&
        !_matchesTenant(credential.user.tenantId, tenantId) &&
        !_matchesTenant(credential.user.tenantSlug, tenantId)) {
      throw StateError('Account is not authorized for staff access.');
    }
    _currentUser = credential.user;
    return credential.user;
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    if (shouldThrowOnAuth) {
      throw StateError('Authentication service unavailable.');
    }
    lastSignUpEmail = email;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }

  @override
  Stream<List<OrderDto>> watchActiveOrders({required String tenantId}) {
    if (shouldThrowOnStream) {
      return Stream.error(StateError('Failed to watch active orders.'));
    }
    final tenantKey = _normalizeTenantKey(tenantId);
    final controller = _orderControllers.putIfAbsent(
      tenantKey,
      () => StreamController<List<OrderDto>>.broadcast(),
    );
    Future.microtask(() => _emitOrdersForTenant(tenantKey));
    return controller.stream;
  }

  @override
  Stream<List<ServiceRequestDto>> watchActiveServiceRequests({
    required String tenantId,
  }) {
    if (shouldThrowOnStream) {
      return Stream.error(StateError('Failed to watch service requests.'));
    }
    final tenantKey = _normalizeTenantKey(tenantId);
    final controller = _requestControllers.putIfAbsent(
      tenantKey,
      () => StreamController<List<ServiceRequestDto>>.broadcast(),
    );
    Future.microtask(() => _emitRequestsForTenant(tenantKey));
    return controller.stream;
  }

  String _normalizeNextOrderStatus(String currentStatus, String nextStatus) {
    final normalizedCurrent =
        currentStatus.toLowerCase().replaceAll('_', '');
    final normalizedNext = nextStatus.toLowerCase().replaceAll('_', '');

    if (normalizedCurrent == 'dispatched' &&
        normalizedNext == 'inpreparation') {
      return 'in_preparation';
    }
    if (normalizedCurrent == 'inpreparation' && normalizedNext == 'served') {
      return 'served';
    }
    if (normalizedCurrent == 'served' && normalizedNext == 'paid') {
      return 'paid';
    }
    throw StateError(
      'Invalid order status transition from $currentStatus to $nextStatus.',
    );
  }

  @override
  Future<OrderDto> advanceOrderStatus({
    required String orderId,
    required String nextStatus,
  }) async {
    if (shouldThrowOnMutation) {
      throw StateError('Failed to advance order status.');
    }

    final orderDs = _orderDataSource;
    if (orderDs != null) {
      for (final entry in orderDs._ordersByKey.entries) {
        final idx = entry.value.indexWhere((o) => o.id == orderId);
        if (idx != -1) {
          final current = entry.value[idx];
          final validatedNext =
              _normalizeNextOrderStatus(current.status, nextStatus);
          final updated = current.copyWith(status: validatedNext);
          entry.value[idx] = updated;
          orderDs._emitOrders(entry.key);
          return updated;
        }
      }
      throw StateError('Order not found.');
    }

    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) {
      throw StateError('Order not found.');
    }
    final current = _orders[idx];
    final validatedNext = _normalizeNextOrderStatus(current.status, nextStatus);
    final updated = current.copyWith(status: validatedNext);
    _orders[idx] = updated;
    _emitOrdersForTenant(_normalizeTenantKey(updated.tenantId));
    return updated;
  }

  String _validateNextRequestStatus(String currentStatus, String nextStatus) {
    final cur = currentStatus.toLowerCase();
    final nxt = nextStatus.toLowerCase();
    if (cur == 'pending' && (nxt == 'acknowledged' || nxt == 'completed')) {
      return nxt;
    }
    if (cur == 'acknowledged' && nxt == 'completed') {
      return nxt;
    }
    throw StateError(
      'Invalid service request transition from $currentStatus to $nextStatus.',
    );
  }

  @override
  Future<ServiceRequestDto> triageServiceRequest({
    required String requestId,
    required String nextStatus,
  }) async {
    if (shouldThrowOnMutation) {
      throw StateError('Failed to update service request.');
    }

    final orderDs = _orderDataSource;
    if (orderDs != null) {
      for (final entry in orderDs._requestsByKey.entries) {
        final idx = entry.value.indexWhere((r) => r.id == requestId);
        if (idx != -1) {
          final old = entry.value[idx];
          final validatedNext =
              _validateNextRequestStatus(old.status, nextStatus);
          final updated = ServiceRequestDto(
            id: old.id,
            tenantId: old.tenantId,
            tableNumber: old.tableNumber,
            guestUid: old.guestUid,
            type: old.type,
            reason: old.reason,
            status: validatedNext,
            createdAt: old.createdAt,
          );
          entry.value[idx] = updated;
          orderDs._emitRequests(entry.key);
          return updated;
        }
      }
      throw StateError('Service request not found.');
    }

    final idx = _serviceRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      throw StateError('Service request not found.');
    }
    final old = _serviceRequests[idx];
    final validatedNext = _validateNextRequestStatus(old.status, nextStatus);
    final updated = ServiceRequestDto(
      id: old.id,
      tenantId: old.tenantId,
      tableNumber: old.tableNumber,
      guestUid: old.guestUid,
      type: old.type,
      reason: old.reason,
      status: validatedNext,
      createdAt: old.createdAt,
    );
    _serviceRequests[idx] = updated;
    _emitRequestsForTenant(_normalizeTenantKey(updated.tenantId));
    return updated;
  }

  bool _isOpenOrderStatus(String status) {
    final normalized = status.toLowerCase().replaceAll('_', '');
    return normalized == 'dispatched' ||
        normalized == 'inpreparation' ||
        normalized == 'served';
  }

  bool _isBillRequestType(String type) {
    final normalized = type.toLowerCase().replaceAll('_', '');
    return normalized == 'requestcheck';
  }

  @override
  Future<int> settleTable({
    required String tenantId,
    required String tableNumber,
    String? billRequestId,
  }) async {
    if (shouldThrowOnMutation) {
      throw StateError('Failed to settle table session.');
    }
    final tenantKey = _normalizeTenantKey(tenantId);

    final orderDs = _orderDataSource;
    if (orderDs != null) {
      if (billRequestId != null) {
        final hasValidBillReq = orderDs._requestsByKey.values
            .expand((e) => e)
            .any(
              (r) =>
                  r.id == billRequestId &&
                  _matchesTenant(r.tenantId, tenantKey) &&
                  r.tableNumber == tableNumber &&
                  (r.status == 'pending' || r.status == 'acknowledged'),
            );
        if (!hasValidBillReq) {
          throw StateError('Bill request not found or already closed.');
        }
      }

      var settledCount = 0;
      for (final entry in orderDs._ordersByKey.entries) {
        var changed = false;
        for (var i = 0; i < entry.value.length; i++) {
          final order = entry.value[i];
          if (_matchesTenant(order.tenantId, tenantKey) &&
              order.tableNumber == tableNumber &&
              _isOpenOrderStatus(order.status)) {
            entry.value[i] = order.copyWith(status: 'paid');
            settledCount++;
            changed = true;
          }
        }
        if (changed) {
          orderDs._emitOrders(entry.key);
        }
      }

      for (final entry in orderDs._requestsByKey.entries) {
        var changed = false;
        for (var i = 0; i < entry.value.length; i++) {
          final req = entry.value[i];
          final matchesBill = billRequestId != null && req.id == billRequestId;
          final matchesOpenCheck =
              _matchesTenant(req.tenantId, tenantKey) &&
                  req.tableNumber == tableNumber &&
                  _isBillRequestType(req.type) &&
                  (req.status == 'pending' || req.status == 'acknowledged');
          if (matchesBill || matchesOpenCheck) {
            entry.value[i] = ServiceRequestDto(
              id: req.id,
              tenantId: req.tenantId,
              tableNumber: req.tableNumber,
              guestUid: req.guestUid,
              type: req.type,
              reason: req.reason,
              status: 'completed',
              createdAt: req.createdAt,
            );
            changed = true;
          }
        }
        if (changed) {
          orderDs._emitRequests(entry.key);
        }
      }

      _emitOrdersForTenant(tenantKey);
      _emitRequestsForTenant(tenantKey);
      return settledCount;
    }

    if (billRequestId != null) {
      final hasValidBillReq = _serviceRequests.any(
        (r) =>
            r.id == billRequestId &&
            _matchesTenant(r.tenantId, tenantKey) &&
            r.tableNumber == tableNumber &&
            (r.status == 'pending' || r.status == 'acknowledged'),
      );
      if (!hasValidBillReq) {
        throw StateError('Bill request not found or already closed.');
      }
    }

    var settledCount = 0;
    for (var i = 0; i < _orders.length; i++) {
      final order = _orders[i];
      if (_matchesTenant(order.tenantId, tenantKey) &&
          order.tableNumber == tableNumber &&
          _isOpenOrderStatus(order.status)) {
        _orders[i] = order.copyWith(status: 'paid');
        settledCount++;
      }
    }

    for (var i = 0; i < _serviceRequests.length; i++) {
      final req = _serviceRequests[i];
      final matchesBill = billRequestId != null && req.id == billRequestId;
      final matchesOpenCheck =
          _matchesTenant(req.tenantId, tenantKey) &&
              req.tableNumber == tableNumber &&
              _isBillRequestType(req.type) &&
              (req.status == 'pending' || req.status == 'acknowledged');
      if (matchesBill || matchesOpenCheck) {
        _serviceRequests[i] = ServiceRequestDto(
          id: req.id,
          tenantId: req.tenantId,
          tableNumber: req.tableNumber,
          guestUid: req.guestUid,
          type: req.type,
          reason: req.reason,
          status: 'completed',
          createdAt: req.createdAt,
        );
      }
    }

    _emitOrdersForTenant(tenantKey);
    _emitRequestsForTenant(tenantKey);
    return settledCount;
  }

  void dispose() {
    _orderDataSource?._tenantChangeListeners.remove(_onGuestOrderSourceChanged);
    for (final c in _orderControllers.values) {
      c.close();
    }
    for (final c in _requestControllers.values) {
      c.close();
    }
  }
}
