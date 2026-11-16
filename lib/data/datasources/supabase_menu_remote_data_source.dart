import '../dtos/category_dto.dart';
import '../dtos/menu_item_dto.dart';
import '../dtos/tenant_dto.dart';
import 'menu_remote_data_source.dart';

class SupabaseMenuRemoteDataSource implements MenuRemoteDataSource {
  @override
  Future<TenantDto> getRestaurantProfile(String tenantId) async {
    throw UnimplementedError(
      'Live Supabase backend is not configured. Run with USE_MOCK_DATA=true.',
    );
  }

  @override
  Future<List<CategoryDto>> getCategories(String tenantId) async {
    throw UnimplementedError(
      'Live Supabase backend is not configured. Run with USE_MOCK_DATA=true.',
    );
  }

  @override
  Future<List<MenuItemDto>> getMenuItems(
    String tenantId, {
    String? categoryId,
    String? searchQuery,
  }) async {
    throw UnimplementedError(
      'Live Supabase backend is not configured. Run with USE_MOCK_DATA=true.',
    );
  }
}
