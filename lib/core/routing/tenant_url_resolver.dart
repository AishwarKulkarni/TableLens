import '../config/app_config.dart';

enum AppRouteType { menu, staff }

class ResolvedUrlSession {
  final String tenantId;
  final String? tableNumber;
  final AppRouteType routeType;

  const ResolvedUrlSession({
    required this.tenantId,
    this.tableNumber,
    this.routeType = AppRouteType.menu,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResolvedUrlSession &&
          runtimeType == other.runtimeType &&
          tenantId == other.tenantId &&
          tableNumber == other.tableNumber &&
          routeType == other.routeType;

  @override
  int get hashCode =>
      tenantId.hashCode ^ tableNumber.hashCode ^ routeType.hashCode;

  @override
  String toString() =>
      'ResolvedUrlSession(tenantId: $tenantId, tableNumber: $tableNumber, routeType: $routeType)';
}

class TenantUrlResolver {
  static ResolvedUrlSession resolve(Uri uri) {
    String? tenant;
    String? table;
    var routeType = AppRouteType.menu;

    if (uri.queryParameters.containsKey('tenant')) {
      tenant = uri.queryParameters['tenant'];
    }
    if (uri.queryParameters.containsKey('table')) {
      table = uri.queryParameters['table'];
    }
    if (_isStaffQueryFlag(uri.queryParameters['staff'])) {
      routeType = AppRouteType.staff;
    }

    if (uri.scheme != 'file') {
      _extractFromSegments(
        uri.pathSegments,
        onTenant: (t) => tenant ??= t,
        onTable: (tbl) => table ??= tbl,
        onStaff: () => routeType = AppRouteType.staff,
      );
    }

    if (uri.hasFragment && _isRouteFragment(uri.fragment)) {
      final fragment = uri.fragment.startsWith('/')
          ? uri.fragment
          : '/${uri.fragment}';
      final fragmentUri = Uri.tryParse(fragment);
      if (fragmentUri != null) {
        if (tenant == null && fragmentUri.queryParameters.containsKey('tenant')) {
          tenant = fragmentUri.queryParameters['tenant'];
        }
        if (table == null && fragmentUri.queryParameters.containsKey('table')) {
          table = fragmentUri.queryParameters['table'];
        }
        if (_isStaffQueryFlag(fragmentUri.queryParameters['staff'])) {
          routeType = AppRouteType.staff;
        }
        _extractFromSegments(
          fragmentUri.pathSegments,
          onTenant: (t) => tenant ??= t,
          onTable: (tbl) => table ??= tbl,
          onStaff: () => routeType = AppRouteType.staff,
        );
      }
    }

    final localTenant = tenant;
    final localTable = table;

    final effectiveTenant =
        (localTenant != null && localTenant.trim().isNotEmpty)
            ? localTenant.trim()
            : AppConfig.defaultTenantId;
    final effectiveTable =
        routeType == AppRouteType.staff
            ? null
            : (localTable != null && localTable.trim().isNotEmpty)
                ? localTable.trim()
                : null;

    return ResolvedUrlSession(
      tenantId: effectiveTenant,
      tableNumber: effectiveTable,
      routeType: routeType,
    );
  }

  static bool _isRouteFragment(String fragment) {
    final trimmed = fragment.trim();
    if (trimmed.isEmpty) return false;
    return fragment.startsWith('/') ||
        fragment.contains('/') ||
        fragment.contains('?') ||
        fragment.contains('=') ||
        trimmed == 'staff';
  }

  static bool _isStaffQueryFlag(String? value) {
    if (value == null) return false;
    final normalized = value.trim().toLowerCase();
    return normalized == '1' || normalized == 'true';
  }

  static void _extractFromSegments(
    List<String> segments, {
    required void Function(String) onTenant,
    required void Function(String) onTable,
    required void Function() onStaff,
  }) {
    if (segments.isEmpty) return;

    final normalizedSegments = segments
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (normalizedSegments.isEmpty) return;

    if (normalizedSegments.contains('staff')) {
      onStaff();
    }

    final tableIndex = normalizedSegments.indexOf('table');
    if (tableIndex >= 0 && tableIndex + 1 < normalizedSegments.length) {
      final candidateTable = normalizedSegments[tableIndex + 1];
      if (candidateTable.isNotEmpty) {
        onTable(candidateTable);
      }
    }

    final firstSegment = normalizedSegments.first;
    if (firstSegment != 'table' &&
        firstSegment != 'staff' &&
        firstSegment != 'index.html' &&
        firstSegment != 'menu') {
      onTenant(firstSegment);
    }
  }
}
