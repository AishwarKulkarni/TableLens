import '../entities/menu_category.dart';
import '../entities/menu_item.dart';
import '../entities/restaurant_profile.dart';

abstract class MenuRepository {
  Future<RestaurantProfile> getRestaurantProfile();
  Future<List<MenuCategory>> getCategories();
  Future<List<MenuItem>> getMenuItems({String? categoryId, String? searchQuery});
}

