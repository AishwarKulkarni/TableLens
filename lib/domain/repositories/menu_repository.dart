import '../entities/menu_category.dart';
import '../entities/menu_item.dart';
import '../entities/restaurant_profile.dart';

abstract class MenuRepository {
  Future<RestaurantProfile> getRestaurantProfile({String? tenantId});
  Future<List<MenuCategory>> getCategories({String? tenantId});
  Future<List<MenuItem>> getMenuItems({
    String? tenantId,
    String? categoryId,
    String? searchQuery,
  });
}
