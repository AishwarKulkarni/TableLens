import '../../core/config/app_config.dart';
import '../../domain/entities/menu_category.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../../domain/repositories/menu_repository.dart';
import '../datasources/menu_remote_data_source.dart';
import '../datasources/mock_menu_remote_data_source.dart';
import '../datasources/supabase_menu_remote_data_source.dart';

class MockMenuRepository implements MenuRepository {
  final MenuRemoteDataSource _remoteDataSource;

  MockMenuRepository({MenuRemoteDataSource? remoteDataSource})
      : _remoteDataSource = remoteDataSource ??
            (AppConfig.useMockData
                ? MockMenuRemoteDataSource()
                : SupabaseMenuRemoteDataSource());

  @override
  Future<RestaurantProfile> getRestaurantProfile({String? tenantId}) async {
    final effectiveTenant = (tenantId != null && tenantId.isNotEmpty)
        ? tenantId
        : AppConfig.defaultTenantId;
    final dto = await _remoteDataSource.getRestaurantProfile(effectiveTenant);
    return dto.toDomain();
  }

  @override
  Future<List<MenuCategory>> getCategories({String? tenantId}) async {
    final effectiveTenant = (tenantId != null && tenantId.isNotEmpty)
        ? tenantId
        : AppConfig.defaultTenantId;
    final dtos = await _remoteDataSource.getCategories(effectiveTenant);
    return dtos.map((dto) => dto.toDomain()).toList();
  }

  @override
  Future<List<MenuItem>> getMenuItems({
    String? tenantId,
    String? categoryId,
    String? searchQuery,
  }) async {
    final effectiveTenant = (tenantId != null && tenantId.isNotEmpty)
        ? tenantId
        : AppConfig.defaultTenantId;
    final dtos = await _remoteDataSource.getMenuItems(
      effectiveTenant,
      categoryId: categoryId,
      searchQuery: searchQuery,
    );
    return dtos.map((dto) => dto.toDomain()).toList();
  }
}
