import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';

class SupabaseTenantResolver {
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final Map<String, String> _slugToUuidCache = {};

  static SupabaseClient getDefaultClient() {
    if (!AppConfig.isSupabaseConfigured) {
      throw StateError(
        'Supabase is not configured. Provide SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }
    return Supabase.instance.client;
  }

  static bool isUuid(String value) => _uuidPattern.hasMatch(value.trim());

  void cacheSlugMapping(String slug, String uuid) {
    if (slug.isNotEmpty && uuid.isNotEmpty) {
      _slugToUuidCache[slug] = uuid;
    }
  }

  Future<String> resolveTenantUuid(
    SupabaseClient client,
    String tenantIdOrSlug,
  ) async {
    final normalized = tenantIdOrSlug.trim();
    if (normalized.isEmpty) {
      return resolveTenantUuid(client, AppConfig.defaultTenantId);
    }
    if (isUuid(normalized)) {
      return normalized;
    }
    final cached = _slugToUuidCache[normalized];
    if (cached != null) {
      return cached;
    }

    final row = await client
        .from('tenants')
        .select('id')
        .eq('slug', normalized)
        .eq('is_active', true)
        .maybeSingle();

    if (row == null || row['id'] == null) {
      throw StateError('Active restaurant "$normalized" was not found.');
    }

    final uuid = row['id'] as String;
    _slugToUuidCache[normalized] = uuid;
    return uuid;
  }
}
