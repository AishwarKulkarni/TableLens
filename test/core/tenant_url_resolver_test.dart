import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/core/config/app_config.dart';
import 'package:table_lens/core/routing/tenant_url_resolver.dart';

void main() {
  group('TenantUrlResolver', () {
    test('resolves table-first query parameter to default saffron-spice tenant', () {
      final uri = Uri.parse('https://app.tablelens.com/?table=12');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('saffron-spice'));
      expect(result.tableNumber, equals('12'));
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('resolves table path segment with default saffron-spice fallback', () {
      final uri = Uri.parse('https://app.tablelens.com/table/7');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals(AppConfig.defaultTenantId));
      expect(result.tableNumber, equals('7'));
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('resolves explicit tenant and table from query parameters', () {
      final uri =
          Uri.parse('https://app.tablelens.com/?tenant=saffron-spice&table=4');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('saffron-spice'));
      expect(result.tableNumber, equals('4'));
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('resolves tenant from path segment and table from query parameter', () {
      final uri = Uri.parse('https://app.tablelens.com/saffron-spice?table=4');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('saffron-spice'));
      expect(result.tableNumber, equals('4'));
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('resolves tenant and table from nested path segments', () {
      final uri =
          Uri.parse('https://app.tablelens.com/saffron-spice/table/18');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('saffron-spice'));
      expect(result.tableNumber, equals('18'));
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('falls back to default tenant and null table when URL is bare root', () {
      final uri = Uri.parse('https://app.tablelens.com/');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('saffron-spice'));
      expect(result.tableNumber, isNull);
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('resolves table-first web hash fragments to saffron-spice', () {
      final uri = Uri.parse('https://app.tablelens.com/#/table/5');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('saffron-spice'));
      expect(result.tableNumber, equals('5'));
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('resolves tenant-prefixed hash fragments for guest menu', () {
      final uri = Uri.parse('https://app.tablelens.com/#/bistro-42/table/9');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals('bistro-42'));
      expect(result.tableNumber, equals('9'));
      expect(result.routeType, equals(AppRouteType.menu));
    });

    test('resolves /staff path to staff route with default tenant', () {
      final uri = Uri.parse('https://app.tablelens.com/staff');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.routeType, equals(AppRouteType.staff));
      expect(result.tenantId, equals(AppConfig.defaultTenantId));
      expect(result.tableNumber, isNull);
    });

    test('resolves /<tenant>/staff path to staff route with tenant', () {
      final uri = Uri.parse('https://app.tablelens.com/bistro-42/staff');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.routeType, equals(AppRouteType.staff));
      expect(result.tenantId, equals('bistro-42'));
      expect(result.tableNumber, isNull);
    });

    test('resolves /staff?tenant=<tenant> and /?staff=1 query forms', () {
      final staffWithTenantQuery =
          Uri.parse('https://app.tablelens.com/staff?tenant=bistro-42');
      final res1 = TenantUrlResolver.resolve(staffWithTenantQuery);
      expect(res1.routeType, equals(AppRouteType.staff));
      expect(res1.tenantId, equals('bistro-42'));
      expect(res1.tableNumber, isNull);

      final staffQueryFlag =
          Uri.parse('https://app.tablelens.com/?staff=1&tenant=saffron-spice');
      final res2 = TenantUrlResolver.resolve(staffQueryFlag);
      expect(res2.routeType, equals(AppRouteType.staff));
      expect(res2.tenantId, equals('saffron-spice'));
      expect(res2.tableNumber, isNull);
    });

    test('resolves #/staff and #/<tenant>/staff hash routes', () {
      final hashStaff = Uri.parse('https://app.tablelens.com/#/staff');
      final res1 = TenantUrlResolver.resolve(hashStaff);
      expect(res1.routeType, equals(AppRouteType.staff));
      expect(res1.tenantId, equals(AppConfig.defaultTenantId));
      expect(res1.tableNumber, isNull);

      final hashTenantStaff =
          Uri.parse('https://app.tablelens.com/#/bistro-42/staff');
      final res2 = TenantUrlResolver.resolve(hashTenantStaff);
      expect(res2.routeType, equals(AppRouteType.staff));
      expect(res2.tenantId, equals('bistro-42'));
      expect(res2.tableNumber, isNull);
    });

    test('ignores plain anchor fragments like #desserts on /table/5', () {
      final uri = Uri.parse('https://app.tablelens.com/table/5#desserts');
      final result = TenantUrlResolver.resolve(uri);

      expect(result.tenantId, equals(AppConfig.defaultTenantId));
      expect(result.tableNumber, equals('5'));
      expect(result.routeType, equals(AppRouteType.menu));
    });
  });
}
