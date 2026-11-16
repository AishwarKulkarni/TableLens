import '../../core/config/app_config.dart';
import '../dtos/category_dto.dart';
import '../dtos/menu_item_dto.dart';
import '../dtos/tenant_dto.dart';
import '../fixtures/kitchen14_fixture.dart';
import '../fixtures/sakura_bistro_fixture.dart';
import 'menu_remote_data_source.dart';

class MockMenuRemoteDataSource implements MenuRemoteDataSource {
  final Map<String, TenantDto> _tenants;
  final Map<String, List<CategoryDto>> _categories;
  final Map<String, List<MenuItemDto>> _menuItems;
  final Duration latency;

  MockMenuRemoteDataSource({
    this.latency = const Duration(milliseconds: 100),
    Map<String, TenantDto>? tenants,
    Map<String, List<CategoryDto>>? categories,
    Map<String, List<MenuItemDto>>? menuItems,
  })  : _tenants = tenants ?? {
          Kitchen14Fixture.restaurant.id:
              TenantDto.fromDomain(Kitchen14Fixture.restaurant),
          SakuraBistroFixture.restaurant.id:
              TenantDto.fromDomain(SakuraBistroFixture.restaurant),
        },
        _categories = categories ?? {
          Kitchen14Fixture.restaurant.id: Kitchen14Fixture.categories
              .map((c) => CategoryDto.fromDomain(
                    c,
                    tenantId: Kitchen14Fixture.restaurant.id,
                  ))
              .toList(),
          SakuraBistroFixture.restaurant.id: SakuraBistroFixture.categories
              .map((c) => CategoryDto.fromDomain(
                    c,
                    tenantId: SakuraBistroFixture.restaurant.id,
                  ))
              .toList(),
        },
        _menuItems = menuItems ?? {
          Kitchen14Fixture.restaurant.id: Kitchen14Fixture.menuItems
              .map((m) => MenuItemDto.fromDomain(
                    m,
                    tenantId: Kitchen14Fixture.restaurant.id,
                  ))
              .toList(),
          SakuraBistroFixture.restaurant.id: SakuraBistroFixture.menuItems
              .map((m) => MenuItemDto.fromDomain(
                    m,
                    tenantId: SakuraBistroFixture.restaurant.id,
                  ))
              .toList(),
        };

  @override
  Future<TenantDto> getRestaurantProfile(String tenantId) async {
    if (latency > Duration.zero) {
      await Future.delayed(latency);
    }
    final tenant = _tenants[tenantId] ?? _tenants[AppConfig.defaultTenantId];
    if (tenant == null) {
      throw Exception('Tenant not found: $tenantId');
    }
    return tenant;
  }

  @override
  Future<List<CategoryDto>> getCategories(String tenantId) async {
    if (latency > Duration.zero) {
      await Future.delayed(latency);
    }
    return _categories[tenantId] ??
        _categories[AppConfig.defaultTenantId] ??
        const [];
  }

  @override
  Future<List<MenuItemDto>> getMenuItems(
    String tenantId, {
    String? categoryId,
    String? searchQuery,
  }) async {
    if (latency > Duration.zero) {
      await Future.delayed(latency);
    }
    var items = _menuItems[tenantId] ??
        _menuItems[AppConfig.defaultTenantId] ??
        const [];

    if (categoryId != null && categoryId.isNotEmpty) {
      items = items.where((i) => i.categoryId == categoryId).toList();
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = searchQuery.toLowerCase().trim();
      items = items.where((i) {
        final matchesName = i.name.toLowerCase().contains(query);
        final matchesDesc = i.description.toLowerCase().contains(query);
        return matchesName || matchesDesc;
      }).toList();
    }

    return items;
  }
}
