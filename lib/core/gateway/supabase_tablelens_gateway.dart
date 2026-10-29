import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/models/dish.dart';
import '../domain/models/menu_category.dart';
import '../domain/models/order.dart';
import '../domain/models/order_draft.dart';
import '../domain/models/restaurant_table.dart';
import '../domain/models/user_session.dart';
import '../domain/models/venue.dart';
import '../domain/models/venue_theme.dart';
import '../utils/menu_pricing.dart';
import '../utils/table_url_service.dart';
import 'tablelens_gateway.dart';

/// Production-ready implementation of [TableLensGateway] backed by Supabase.
class SupabaseTableLensGateway implements TableLensGateway {
  final SupabaseClient client;

  @override
  late final AuthVenueService authService;

  @override
  late final MenuRepository menuRepository;

  @override
  late final OrderRepository orderRepository;

  @override
  late final TableRepository tableRepository;

  @override
  late final StorageService storageService;

  SupabaseTableLensGateway({required this.client}) {
    authService = SupabaseAuthVenueService(client: client);
    menuRepository = SupabaseMenuRepository(client: client);
    orderRepository = SupabaseOrderRepository(client: client);
    tableRepository = SupabaseTableRepository(client: client);
    storageService = SupabaseStorageService(client: client);
  }
}

/// Authentication and Venue Onboarding backed by Supabase Auth and Postgres.
class SupabaseAuthVenueService implements AuthVenueService {
  final SupabaseClient client;
  String? _cachedVenueId;
  final _authStreamController = StreamController<UserSession?>.broadcast();
  StreamSubscription<AuthState>? _sub;

  SupabaseAuthVenueService({required this.client}) {
    _initAuthListener();
  }

  void _initAuthListener() {
    _sub = client.auth.onAuthStateChange.listen((data) async {
      final user = data.session?.user ?? client.auth.currentUser;
      if (user == null) {
        _cachedVenueId = null;
        if (!_authStreamController.isClosed) {
          _authStreamController.add(null);
        }
        return;
      }

      await _hydrateVenueId(user.id);
      if (!_authStreamController.isClosed) {
        _authStreamController.add(
          UserSession(
            id: user.id,
            email: user.email ?? '',
            venueId: _cachedVenueId,
          ),
        );
      }
    });
  }

  Future<void> _hydrateVenueId(String userId) async {
    try {
      final res = await client
          .from('profiles')
          .select('venue_id')
          .eq('id', userId)
          .maybeSingle();
      _cachedVenueId = res?['venue_id'] as String?;
    } catch (_) {
      // Ignore transient network errors on hydration
    }
  }

  @override
  UserSession? get currentUser {
    final user = client.auth.currentUser;
    if (user == null) return null;
    return UserSession(
      id: user.id,
      email: user.email ?? '',
      venueId: _cachedVenueId,
    );
  }

  @override
  String? get currentVenueId => _cachedVenueId;

  @override
  Stream<UserSession?> get authStateChanges => _authStreamController.stream;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return const AuthResult.failure('Sign in failed: no user returned');
      }

      await _hydrateVenueId(user.id);
      final session = UserSession(
        id: user.id,
        email: user.email ?? '',
        venueId: _cachedVenueId,
      );
      _authStreamController.add(session);
      return AuthResult.success(session);
    } on AuthException catch (e) {
      return AuthResult.failure(e.message);
    } catch (e) {
      return AuthResult.failure(e.toString());
    }
  }

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return const AuthResult.failure('Sign up failed: no user returned');
      }

      _cachedVenueId = null;
      final session = UserSession(
        id: user.id,
        email: user.email ?? '',
        venueId: null,
      );
      _authStreamController.add(session);
      return AuthResult.success(session);
    } on AuthException catch (e) {
      return AuthResult.failure(e.message);
    } catch (e) {
      return AuthResult.failure(e.toString());
    }
  }

  @override
  Future<void> signOut() async {
    await client.auth.signOut();
    _cachedVenueId = null;
    _authStreamController.add(null);
  }

  @override
  Future<Venue> createVenueAndClaimSlug({
    required String name,
    required String slug,
  }) async {
    final cleanSlug = slug.trim().toLowerCase();
    if (!TableUrlService.isValidVenueSlug(cleanSlug)) {
      throw ArgumentError.value(slug, 'slug', 'Invalid venue slug format');
    }

    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Must be authenticated to create a venue');
    }

    // Insert new venue
    final venueRow = await client
        .from('venues')
        .insert({
          'name': name.trim(),
          'slug': cleanSlug,
          'owner_user_id': user.id,
          'currency': 'INR',
          'theme': {'primary_color': '#FF5722'},
        })
        .select()
        .single();

    final venueId = venueRow['id'] as String;

    // Link venue to owner profile
    await client
        .from('profiles')
        .update({'venue_id': venueId})
        .eq('id', user.id);

    _cachedVenueId = venueId;

    final session = UserSession(
      id: user.id,
      email: user.email ?? '',
      venueId: venueId,
    );
    _authStreamController.add(session);

    return _mapVenue(venueRow);
  }

  @override
  Future<Venue?> getCurrentVenue() async {
    final venueId = _cachedVenueId;
    if (venueId == null) return null;
    final row = await client
        .from('venues')
        .select()
        .eq('id', venueId)
        .maybeSingle();
    if (row == null) return null;
    return _mapVenue(row);
  }

  @override
  Future<Venue> updateVenueSettings({
    required String venueId,
    required String name,
    String? primaryColor,
    String? logoPath,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Venue name cannot be empty');
    }

    if (primaryColor != null && !VenueTheme.isValidHex(primaryColor)) {
      throw ArgumentError.value(
        primaryColor,
        'primaryColor',
        'Invalid primary color hex code',
      );
    }

    final themeData = <String, dynamic>{
      if (primaryColor != null) 'primary_color': primaryColor,
      'logo_path': logoPath,
    };

    final row = await client
        .from('venues')
        .update({
          'name': trimmedName,
          'theme': themeData,
        })
        .eq('id', venueId)
        .select()
        .single();

    return _mapVenue(row);
  }

  @override
  Future<Venue?> getVenueBySlug(String slug) async {
    final row = await client
        .from('venues')
        .select()
        .eq('slug', slug.trim().toLowerCase())
        .isFilter('deleted_at', null)
        .maybeSingle();

    if (row == null) return null;
    return _mapVenue(row);
  }

  static Venue _mapVenue(Map<String, dynamic> row) {
    final theme = row['theme'] as Map<String, dynamic>?;
    return Venue(
      id: row['id'] as String,
      name: row['name'] as String,
      slug: row['slug'] as String,
      primaryColor: theme?['primary_color'] as String?,
      logoPath: theme?['logo_path'] as String?,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  void dispose() {
    _sub?.cancel();
    _authStreamController.close();
  }
}

/// Menu Management (Categories & Dishes) backed by Supabase.
class SupabaseMenuRepository implements MenuRepository {
  final SupabaseClient client;

  SupabaseMenuRepository({required this.client});

  @override
  Future<List<MenuCategory>> getCategories(String venueId) async {
    final rows = await client
        .from('categories')
        .select()
        .eq('venue_id', venueId)
        .order('sort_order', ascending: true);

    return (rows as List)
        .map(
          (r) => MenuCategory(
            id: r['id'] as String,
            venueId: r['venue_id'] as String,
            name: r['name'] as String,
            sortOrder: (r['sort_order'] as num).toInt(),
          ),
        )
        .toList();
  }

  @override
  Future<List<Dish>> getDishes(String venueId, {String? categoryId}) async {
    var query = client.from('dishes').select().eq('venue_id', venueId);
    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    }
    final rows = await query.order('sort_order', ascending: true);

    return (rows as List).map((r) => _mapDish(r)).toList();
  }

  @override
  Future<MenuCategory> saveCategory(MenuCategory category) async {
    final payload = <String, dynamic>{
      'venue_id': category.venueId,
      'name': category.name,
      'sort_order': category.sortOrder,
    };
    if (category.id.isNotEmpty && !category.id.startsWith('cat-')) {
      payload['id'] = category.id;
    }

    final row =
        await client.from('categories').upsert(payload).select().single();
    return MenuCategory(
      id: row['id'] as String,
      venueId: row['venue_id'] as String,
      name: row['name'] as String,
      sortOrder: (row['sort_order'] as num).toInt(),
    );
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    await client.from('categories').delete().eq('id', categoryId);
  }

  @override
  Future<void> reorderCategories(
    String venueId,
    List<String> categoryIds,
  ) async {
    final gaps = MenuPricing.computeGapSortOrders(categoryIds.length);
    for (int i = 0; i < categoryIds.length; i++) {
      await client
          .from('categories')
          .update({'sort_order': gaps[i]})
          .eq('id', categoryIds[i]);
    }
  }

  @override
  Future<Dish> saveDish(Dish dish) async {
    final payload = <String, dynamic>{
      'venue_id': dish.venueId,
      'category_id': dish.categoryId,
      'name': dish.name,
      'description': dish.description,
      'price': dish.priceInPaise,
      'is_available': dish.isAvailable,
      'model_path': dish.modelGlbPath,
      'usdz_path': dish.modelUsdzPath,
      'photo_path': dish.photoPath,
      'sort_order': dish.sortOrder,
    };
    if (dish.id.isNotEmpty && !dish.id.startsWith('dish-')) {
      payload['id'] = dish.id;
    }

    final row = await client.from('dishes').upsert(payload).select().single();
    return _mapDish(row);
  }

  @override
  Future<void> deleteDish(String dishId) async {
    await client.from('dishes').delete().eq('id', dishId);
  }

  @override
  Future<void> toggleDishAvailability({
    required String dishId,
    required bool isAvailable,
  }) async {
    await client
        .from('dishes')
        .update({'is_available': isAvailable})
        .eq('id', dishId);
  }

  static Dish _mapDish(Map<String, dynamic> r) {
    return Dish(
      id: r['id'] as String,
      venueId: r['venue_id'] as String,
      categoryId: r['category_id'] as String,
      name: r['name'] as String,
      description: (r['description'] as String?) ?? '',
      priceInPaise: (r['price'] as num).toInt(),
      isAvailable: (r['is_available'] as bool?) ?? true,
      modelGlbPath: r['model_path'] as String?,
      modelUsdzPath: r['usdz_path'] as String?,
      photoPath: r['photo_path'] as String?,
      sortOrder: (r['sort_order'] as num?)?.toInt() ?? 10,
    );
  }
}

/// Order Management & Real-Time Kitchen Operations backed by Supabase.
class SupabaseOrderRepository implements OrderRepository {
  final SupabaseClient client;

  SupabaseOrderRepository({required this.client});

  @override
  Future<OrderSubmissionResult> submitOrder(OrderDraft draft) async {
    // 1. Resolve table_id if null
    String? tableId = draft.tableId;
    if (tableId == null) {
      final tableRow = await client
          .from('tables')
          .select('id')
          .eq('venue_id', draft.venueId)
          .eq('table_number', draft.tableNumber)
          .maybeSingle();
      tableId = tableRow?['id'] as String?;
    }

    if (tableId == null) {
      throw StateError(
        'Table ${draft.tableNumber} does not exist for this venue.',
      );
    }

    // 2. Insert order header
    final orderRow = await client
        .from('orders')
        .insert({
          'venue_id': draft.venueId,
          'table_id': tableId,
          'table_number': draft.tableNumber,
          'status': 'pending',
        })
        .select()
        .single();

    final orderId = orderRow['id'] as String;

    // 3. Insert line items with frozen price and name snapshots
    final lineItemsPayload = draft.items.map((item) {
      return {
        'order_id': orderId,
        'dish_id': item.dish.id.startsWith('dish-') ? null : item.dish.id,
        'dish_name_snapshot': item.dish.name,
        'dish_price_snapshot': item.dish.priceInPaise,
        'quantity': item.quantity,
        'special_request': item.specialRequest,
      };
    }).toList();

    final lineItemRows =
        await client.from('line_items').insert(lineItemsPayload).select();

    final items = (lineItemRows as List).map((li) {
      return OrderItemSnapshot(
        id: li['id'] as String,
        orderId: li['order_id'] as String,
        dishId: (li['dish_id'] as String?) ?? '',
        dishNameSnapshot: li['dish_name_snapshot'] as String,
        dishPriceSnapshot: (li['dish_price_snapshot'] as num).toInt(),
        quantity: (li['quantity'] as num).toInt(),
        specialRequest: li['special_request'] as String?,
      );
    }).toList();

    final order = Order(
      id: orderId,
      venueId: orderRow['venue_id'] as String,
      tableNumber: (orderRow['table_number'] as num).toInt(),
      tableId: orderRow['table_id'] as String?,
      status: OrderStatus.pending,
      submittedAt: DateTime.tryParse(orderRow['submitted_at']?.toString() ?? '') ??
          DateTime.now(),
      items: items,
    );

    return OrderSubmissionResult(orderId: orderId, order: order);
  }

  @override
  Future<Order?> getOrderByToken(String orderId) async {
    try {
      final res = await client.rpc(
        'get_order_by_id',
        params: {'p_order_id': orderId},
      );
      if (res == null) return null;
      final orderMap = res['order'] as Map<String, dynamic>?;
      if (orderMap == null) return null;
      final lineItemsRaw = res['line_items'] as List<dynamic>? ?? [];

      final items = lineItemsRaw.map((li) {
        return OrderItemSnapshot(
          id: li['id'] as String,
          orderId: li['order_id'] as String,
          dishId: (li['dish_id'] as String?) ?? '',
          dishNameSnapshot: li['dish_name_snapshot'] as String,
          dishPriceSnapshot: (li['dish_price_snapshot'] as num).toInt(),
          quantity: (li['quantity'] as num).toInt(),
          specialRequest: li['special_request'] as String?,
        );
      }).toList();

      return Order(
        id: orderMap['id'] as String,
        venueId: orderMap['venue_id'] as String,
        tableNumber: (orderMap['table_number'] as num).toInt(),
        tableId: orderMap['table_id'] as String?,
        status: orderMap['status'] == 'done'
            ? OrderStatus.done
            : OrderStatus.pending,
        submittedAt:
            DateTime.tryParse(orderMap['submitted_at']?.toString() ?? '') ??
                DateTime.now(),
        completedAt: orderMap['completed_at'] != null
            ? DateTime.tryParse(orderMap['completed_at'].toString())
            : null,
        items: items,
      );
    } catch (_) {
      // Direct REST fallback
      final orderRow = await client
          .from('orders')
          .select('*, line_items(*)')
          .eq('id', orderId)
          .maybeSingle();
      if (orderRow == null) return null;
      return _mapOrderWithLineItems(orderRow);
    }
  }

  @override
  Stream<List<Order>> watchActiveOrders(String venueId) {
    late StreamController<List<Order>> controller;
    RealtimeChannel? channel;

    Future<void> fetchPendingOrders() async {
      try {
        final rows = await client
            .from('orders')
            .select('*, line_items(*)')
            .eq('venue_id', venueId)
            .eq('status', 'pending')
            .order('submitted_at', ascending: true);

        final orders =
            (rows as List).map((r) => _mapOrderWithLineItems(r)).toList();
        if (!controller.isClosed) {
          controller.add(orders);
        }
      } catch (e) {
        if (!controller.isClosed) {
          controller.addError(e);
        }
      }
    }

    controller = StreamController<List<Order>>.broadcast(
      onListen: () {
        fetchPendingOrders();
        channel = client.channel('kitchen-orders-$venueId')
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'venue_id',
              value: venueId,
            ),
            callback: (payload) {
              fetchPendingOrders();
            },
          )
          ..subscribe();
      },
      onCancel: () {
        channel?.unsubscribe();
      },
    );

    return controller.stream;
  }

  @override
  Future<void> markOrderDone(String orderId) async {
    await client
        .from('orders')
        .update({
          'status': 'done',
          'completed_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', orderId);
  }

  @override
  Future<void> recallOrder(String orderId) async {
    await client
        .from('orders')
        .update({
          'status': 'pending',
          'completed_at': null,
        })
        .eq('id', orderId);
  }

  @override
  Future<int> getOrderHistoryCount(
    String venueId, {
    DateTime? startDate,
    DateTime? endDate,
    String? tableId,
    OrderStatus? status,
  }) async {
    var query = client
        .from('orders')
        .count(CountOption.exact)
        .eq('venue_id', venueId);

    if (tableId != null && tableId.isNotEmpty) {
      query = query.eq('table_id', tableId);
    }
    if (status != null) {
      query = query.eq(
        'status',
        status == OrderStatus.done ? 'done' : 'pending',
      );
    }
    if (startDate != null) {
      query = query.gte('submitted_at', startDate.toUtc().toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('submitted_at', endDate.toUtc().toIso8601String());
    }

    return await query;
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
    var query = client
        .from('orders')
        .select('*, line_items(*)')
        .eq('venue_id', venueId);

    if (tableId != null && tableId.isNotEmpty) {
      query = query.eq('table_id', tableId);
    }
    if (status != null) {
      query = query.eq(
        'status',
        status == OrderStatus.done ? 'done' : 'pending',
      );
    }
    if (startDate != null) {
      query = query.gte('submitted_at', startDate.toUtc().toIso8601String());
    }
    if (endDate != null) {
      query = query.lte('submitted_at', endDate.toUtc().toIso8601String());
    }

    final startIndex = (page - 1) * pageSize;
    final endIndex = startIndex + pageSize - 1;

    final rows = await query
        .order('submitted_at', ascending: false)
        .range(startIndex, endIndex);

    return (rows as List).map((r) => _mapOrderWithLineItems(r)).toList();
  }

  static Order _mapOrderWithLineItems(Map<String, dynamic> r) {
    final lineItemsRaw = r['line_items'] as List<dynamic>? ?? [];
    final items = lineItemsRaw.map((li) {
      return OrderItemSnapshot(
        id: li['id'] as String,
        orderId: li['order_id'] as String,
        dishId: (li['dish_id'] as String?) ?? '',
        dishNameSnapshot: li['dish_name_snapshot'] as String,
        dishPriceSnapshot: (li['dish_price_snapshot'] as num).toInt(),
        quantity: (li['quantity'] as num).toInt(),
        specialRequest: li['special_request'] as String?,
      );
    }).toList();

    return Order(
      id: r['id'] as String,
      venueId: r['venue_id'] as String,
      tableNumber: (r['table_number'] as num).toInt(),
      tableId: r['table_id'] as String?,
      status:
          r['status'] == 'done' ? OrderStatus.done : OrderStatus.pending,
      submittedAt: DateTime.tryParse(r['submitted_at']?.toString() ?? '') ??
          DateTime.now(),
      completedAt: r['completed_at'] != null
          ? DateTime.tryParse(r['completed_at'].toString())
          : null,
      items: items,
    );
  }
}

/// Table Management & QR Generation backed by Supabase.
class SupabaseTableRepository implements TableRepository {
  final SupabaseClient client;

  SupabaseTableRepository({required this.client});

  @override
  Future<List<RestaurantTable>> getTables(String venueId) async {
    final rows = await client
        .from('tables')
        .select()
        .eq('venue_id', venueId)
        .order('table_number', ascending: true);

    return (rows as List)
        .map(
          (r) => RestaurantTable(
            id: r['id'] as String,
            venueId: r['venue_id'] as String,
            tableNumber: (r['table_number'] as num).toInt(),
            createdAt:
                DateTime.tryParse(r['created_at']?.toString() ?? '') ??
                    DateTime.now(),
          ),
        )
        .toList();
  }

  @override
  Future<int> getNextTableNumber(String venueId) async {
    final rows = await client
        .from('tables')
        .select('table_number')
        .eq('venue_id', venueId)
        .order('table_number', ascending: false)
        .limit(1);

    if (rows.isEmpty) return 1;
    final maxNum = (rows.first['table_number'] as num).toInt();
    return maxNum + 1;
  }

  @override
  Future<RestaurantTable> createTable({
    required String venueId,
    required int tableNumber,
  }) async {
    if (tableNumber < 1) {
      throw ArgumentError.value(
        tableNumber,
        'tableNumber',
        'Table number must be at least 1.',
      );
    }

    final row = await client
        .from('tables')
        .insert({
          'venue_id': venueId,
          'table_number': tableNumber,
        })
        .select()
        .single();

    return RestaurantTable(
      id: row['id'] as String,
      venueId: row['venue_id'] as String,
      tableNumber: (row['table_number'] as num).toInt(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  Future<bool> hasOrderHistory(String tableId) async {
    final count = await client
        .from('orders')
        .count(CountOption.exact)
        .eq('table_id', tableId);
    return count > 0;
  }

  @override
  Future<void> deleteTable(String tableId) async {
    final hasOrders = await hasOrderHistory(tableId);
    if (hasOrders) {
      throw StateError(
        'Cannot delete table with order history (ON DELETE RESTRICT).',
      );
    }
    await client.from('tables').delete().eq('id', tableId);
  }

  @override
  Future<RestaurantTable?> getTableByNumber({
    required String venueId,
    required int tableNumber,
  }) async {
    final row = await client
        .from('tables')
        .select()
        .eq('venue_id', venueId)
        .eq('table_number', tableNumber)
        .maybeSingle();

    if (row == null) return null;
    return RestaurantTable(
      id: row['id'] as String,
      venueId: row['venue_id'] as String,
      tableNumber: (row['table_number'] as num).toInt(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Asset Storage backed by Supabase Storage Buckets.
class SupabaseStorageService implements StorageService {
  final SupabaseClient client;

  SupabaseStorageService({required this.client});

  @override
  Future<String> uploadDishAsset({
    required String venueId,
    required String dishId,
    required List<int> bytes,
    required String extension,
    String bucket = 'dish-models',
  }) async {
    final path = '$venueId/$dishId.$extension';
    final mimeType = extension == 'glb'
        ? 'model/gltf-binary'
        : (extension == 'usdz'
            ? 'model/vnd.usdz+zip'
            : (extension == 'png' ? 'image/png' : 'image/jpeg'));

    await client.storage.from(bucket).uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(
            upsert: true,
            contentType: mimeType,
            cacheControl: '31536000',
          ),
        );
    return path;
  }

  @override
  Future<String> uploadVenueAsset({
    required String venueId,
    required String fileName,
    required List<int> bytes,
  }) async {
    final path = '$venueId/$fileName';
    await client.storage.from('venue-assets').uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(
            upsert: true,
            cacheControl: '3600',
          ),
        );
    return path;
  }

  @override
  String getAssetPublicUrl({
    required String bucket,
    required String path,
  }) {
    return client.storage.from(bucket).getPublicUrl(path);
  }

  @override
  Future<void> deleteAsset({
    required String bucket,
    required String path,
  }) async {
    await client.storage.from(bucket).remove([path]);
  }
}

