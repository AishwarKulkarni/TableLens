import 'dart:async';
import '../domain/models/venue.dart';
import '../domain/models/menu_category.dart';
import '../domain/models/dish.dart';
import '../domain/models/order.dart';
import '../domain/models/order_draft.dart';
import '../domain/models/restaurant_table.dart';
import '../domain/models/user_session.dart';

/// Authentication and Venue Onboarding service contract.
abstract class AuthVenueService {
  UserSession? get currentUser;
  String? get currentVenueId;
  Stream<UserSession?> get authStateChanges;

  Future<AuthResult> signIn({required String email, required String password});
  Future<AuthResult> signUp({required String email, required String password});
  Future<void> signOut();
  Future<Venue> createVenueAndClaimSlug({required String name, required String slug});
  Future<Venue?> getCurrentVenue();
  Future<Venue> updateVenueSettings({
    required String venueId,
    required String name,
    String? primaryColor,
    String? logoPath,
  });
  Future<Venue?> getVenueBySlug(String slug);
}

/// Menu Management (Categories & Dishes) contract.
abstract class MenuRepository {
  Future<List<MenuCategory>> getCategories(String venueId);
  Future<List<Dish>> getDishes(String venueId, {String? categoryId});
  Future<MenuCategory> saveCategory(MenuCategory category);
  Future<void> deleteCategory(String categoryId);
  Future<void> reorderCategories(String venueId, List<String> categoryIds);
  Future<Dish> saveDish(Dish dish);
  Future<void> deleteDish(String dishId);
  Future<void> toggleDishAvailability({required String dishId, required bool isAvailable});
}

/// Order Management & Real-Time Queue contract.
abstract class OrderRepository {
  Future<OrderSubmissionResult> submitOrder(OrderDraft draft);
  Future<Order?> getOrderByToken(String orderId);
  Stream<List<Order>> watchActiveOrders(String venueId);
  Future<void> markOrderDone(String orderId);
  Future<void> recallOrder(String orderId);
  Future<List<Order>> getOrderHistory(
    String venueId, {
    int page = 1,
    int pageSize = 20,
    DateTime? startDate,
    DateTime? endDate,
    String? tableId,
    OrderStatus? status,
  });
  Future<int> getOrderHistoryCount(
    String venueId, {
    DateTime? startDate,
    DateTime? endDate,
    String? tableId,
    OrderStatus? status,
  });
}

/// Table Management & QR Generation contract.
abstract class TableRepository {
  Future<List<RestaurantTable>> getTables(String venueId);
  Future<RestaurantTable> createTable({required String venueId, required int tableNumber});
  Future<void> deleteTable(String tableId);
  Future<bool> hasOrderHistory(String tableId);
  Future<int> getNextTableNumber(String venueId);
  Future<RestaurantTable?> getTableByNumber({required String venueId, required int tableNumber});
}

/// Asset storage service contract.
abstract class StorageService {
  Future<String> uploadDishAsset({
    required String venueId,
    required String dishId,
    required List<int> bytes,
    required String extension,
    String bucket = 'dish-models',
  });

  Future<String> uploadVenueAsset({
    required String venueId,
    required String fileName,
    required List<int> bytes,
  });

  String getAssetPublicUrl({
    required String bucket,
    required String path,
  });

  Future<void> deleteAsset({
    required String bucket,
    required String path,
  });
}

/// High-Level Domain Gateway Seam unifying all TableLens core services.
abstract class TableLensGateway {
  AuthVenueService get authService;
  MenuRepository get menuRepository;
  OrderRepository get orderRepository;
  TableRepository get tableRepository;
  StorageService get storageService;
}

