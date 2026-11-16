import '../dtos/category_dto.dart';
import '../dtos/menu_item_dto.dart';
import '../dtos/tenant_dto.dart';

abstract class MenuRemoteDataSource {
  Future<TenantDto> getRestaurantProfile(String tenantId);
  Future<List<CategoryDto>> getCategories(String tenantId);
  Future<List<MenuItemDto>> getMenuItems(
    String tenantId, {
    String? categoryId,
    String? searchQuery,
  });
}
