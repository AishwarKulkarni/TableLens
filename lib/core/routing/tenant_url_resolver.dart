import '../config/app_config.dart';

class ResolvedUrlSession {
  final String tenantId;
  final String? tableNumber;

  const ResolvedUrlSession({
    required this.tenantId,
    this.tableNumber,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResolvedUrlSession &&
          runtimeType == other.runtimeType &&
          tenantId == other.tenantId &&
          tableNumber == other.tableNumber;

  @override
  int get hashCode => tenantId.hashCode ^ tableNumber.hashCode;

  @override
  String toString() =>
      'ResolvedUrlSession(tenantId: $tenantId, tableNumber: $tableNumber)';
}

class TenantUrlResolver {
  static ResolvedUrlSession resolve(Uri uri) {
    String? tenant;
    String? table;

    if (uri.queryParameters.containsKey('tenant')) {
      tenant = uri.queryParameters['tenant'];
    }
    if (uri.queryParameters.containsKey('table')) {
      table = uri.queryParameters['table'];
    }

    if (uri.hasFragment && uri.fragment.isNotEmpty) {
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
        if (tenant == null || table == null) {
          _extractFromSegments(
            fragmentUri.pathSegments,
            onTenant: (t) => tenant ??= t,
            onTable: (tbl) => table ??= tbl,
          );
        }
      }
    }

    if ((tenant == null || table == null) && uri.scheme != 'file') {
      _extractFromSegments(
        uri.pathSegments,
        onTenant: (t) => tenant ??= t,
        onTable: (tbl) => table ??= tbl,
      );
    }

    final localTenant = tenant;
    final localTable = table;

    final effectiveTenant =
        (localTenant != null && localTenant.trim().isNotEmpty)
            ? localTenant.trim()
            : AppConfig.defaultTenantId;
    final effectiveTable =
        (localTable != null && localTable.trim().isNotEmpty)
            ? localTable.trim()
            : null;

    return ResolvedUrlSession(
      tenantId: effectiveTenant,
      tableNumber: effectiveTable,
    );
  }

  static void _extractFromSegments(
    List<String> segments, {
    required void Function(String) onTenant,
    required void Function(String) onTable,
  }) {
    if (segments.isEmpty) return;

    final tableIndex = segments.indexOf('table');
    if (tableIndex >= 0 && tableIndex + 1 < segments.length) {
      final candidateTable = segments[tableIndex + 1].trim();
      if (candidateTable.isNotEmpty) {
        onTable(candidateTable);
      }
    }

    final firstSegment = segments.first.trim();
    if (firstSegment.isNotEmpty &&
        firstSegment != 'table' &&
        firstSegment != 'index.html' &&
        firstSegment != 'menu') {
      onTenant(firstSegment);
    }
  }
}
