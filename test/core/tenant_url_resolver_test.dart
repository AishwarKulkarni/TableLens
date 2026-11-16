import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/core/config/app_config.dart';
import 'package:table_lens/core/routing/tenant_url_resolver.dart';

void main() {
  group('TenantUrlResolver', () {
    test('resolves tenant and table from query parameters', () {
      final uri =
          Uri.parse('https://app.tablelens.com/?tenant=sakura-bistro&table=4');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('sakura-bistro'));
      expect(result.tableNumber, equals('4'));
    });

    test('falls back to default tenant when tenant query parameter is absent',
        () {
      final uri = Uri.parse('https://app.tablelens.com/?table=12');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals(AppConfig.defaultTenantId));
      expect(result.tableNumber, equals('12'));
    });

    test('resolves tenant from path segment and table from query parameter',
        () {
      final uri = Uri.parse('https://app.tablelens.com/sakura-bistro?table=4');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('sakura-bistro'));
      expect(result.tableNumber, equals('4'));
    });

    test('resolves tenant and table from nested path segments', () {
      final uri =
          Uri.parse('https://app.tablelens.com/sakura-bistro/table/18');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('sakura-bistro'));
      expect(result.tableNumber, equals('18'));
    });

    test('resolves table path segment with default tenant fallback', () {
      final uri = Uri.parse('https://app.tablelens.com/table/7');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals(AppConfig.defaultTenantId));
      expect(result.tableNumber, equals('7'));
    });

    test('falls back to default tenant and null table when URL is bare root',
        () {
      final uri = Uri.parse('https://app.tablelens.com/');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals(AppConfig.defaultTenantId));
      expect(result.tableNumber, isNull);
    });

    test('resolves tenant and table from web hash fragments', () {
      final uri =
          Uri.parse('https://app.tablelens.com/#/sakura-bistro?table=4');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('sakura-bistro'));
      expect(result.tableNumber, equals('4'));
    });
  });
}
