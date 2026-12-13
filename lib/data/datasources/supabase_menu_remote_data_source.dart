import 'package:supabase_flutter/supabase_flutter.dart';

import '../dtos/category_dto.dart';
import '../dtos/menu_item_dto.dart';
import '../dtos/tenant_dto.dart';
import 'menu_remote_data_source.dart';
import 'supabase_tenant_resolver.dart';

class SupabaseMenuRemoteDataSource implements MenuRemoteDataSource {
  final SupabaseClient? _injectedClient;
  final SupabaseTenantResolver _tenantResolver;

  SupabaseMenuRemoteDataSource({
    SupabaseClient? client,
    SupabaseTenantResolver? tenantResolver,
  })  : _injectedClient = client,
        _tenantResolver = tenantResolver ?? SupabaseTenantResolver();

  SupabaseClient get _client =>
      _injectedClient ?? SupabaseTenantResolver.getDefaultClient();

  @override
  Future<TenantDto> getRestaurantProfile(String tenantId) async {
    final normalized = tenantId.trim();
    final filterColumn =
        SupabaseTenantResolver.isUuid(normalized) ? 'id' : 'slug';

    final data = await _client
        .from('tenants')
        .select()
        .eq(filterColumn, normalized)
        .eq('is_active', true)
        .single();

    final dto = TenantDto.fromJson(data);
    _tenantResolver.cacheSlugMapping(dto.slug, dto.id);
    return dto;
  }

  @override
  Future<List<CategoryDto>> getCategories(String tenantId) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);

    final rows = await _client
        .from('categories')
        .select()
        .eq('tenant_id', tenantUuid)
        .order('sort_order', ascending: true);

    return rows
        .map<CategoryDto>((row) => CategoryDto.fromJson(row))
        .toList();
  }

  @override
  Future<List<MenuItemDto>> getMenuItems(
    String tenantId, {
    String? categoryId,
    String? searchQuery,
  }) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);

    var query = _client
        .from('menu_items')
        .select('*, menu_item_modifier_groups(*, menu_item_modifier_options(*))')
        .eq('tenant_id', tenantUuid)
        .eq('is_available', true);

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final sanitized = searchQuery.trim().replaceAll(',', '');
      query = query.or('name.ilike.%$sanitized%,description.ilike.%$sanitized%');
    }

    final rows = await query.order('name', ascending: true);

    return rows
        .map<MenuItemDto>((row) => MenuItemDto.fromJson(row))
        .toList();
  }
}
