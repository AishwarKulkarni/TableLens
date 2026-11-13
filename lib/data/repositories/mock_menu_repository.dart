import '../../domain/entities/menu_category.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../../domain/repositories/menu_repository.dart';
import '../fixtures/kitchen14_fixture.dart';

class MockMenuRepository implements MenuRepository {
  @override
  Future<RestaurantProfile> getRestaurantProfile() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return Kitchen14Fixture.restaurant;
  }

  @override
  Future<List<MenuCategory>> getCategories() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return Kitchen14Fixture.categories;
  }

  @override
  Future<List<MenuItem>> getMenuItems({String? categoryId, String? searchQuery}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    var items = Kitchen14Fixture.menuItems;

    if (categoryId != null && categoryId.isNotEmpty) {
      items = items.where((item) => item.categoryId == categoryId).toList();
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = searchQuery.toLowerCase().trim();
      items = items.where((item) {
        final matchesName = item.name.toLowerCase().contains(query);
        final matchesDesc = item.description.toLowerCase().contains(query);
        return matchesName || matchesDesc;
      }).toList();
    }

    return items;
  }
}

