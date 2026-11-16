import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';
import '../core/routing/tenant_url_resolver.dart';
import '../domain/entities/table_session.dart';

class TableSessionState extends Equatable {
  final TableSession? session;
  final bool isPromptOpen;

  const TableSessionState({
    this.session,
    this.isPromptOpen = false,
  });

  bool get hasTable => session != null && session!.tableNumber.isNotEmpty;
  String get tableNumber => session?.tableNumber ?? '';
  String get tenantId => session?.tenantId ?? AppConfig.defaultTenantId;

  TableSessionState copyWith({
    TableSession? session,
    bool? isPromptOpen,
    bool clearSession = false,
  }) {
    return TableSessionState(
      session: clearSession ? null : (session ?? this.session),
      isPromptOpen: isPromptOpen ?? this.isPromptOpen,
    );
  }

  @override
  List<Object?> get props => [session, isPromptOpen];
}

class TableSessionCubit extends Cubit<TableSessionState> {
  static const String tenantStorageKey = 'tablelens_active_tenant';
  static const String tableStorageKey = 'tablelens_active_table';

  final SharedPreferences? prefs;

  TableSessionCubit({this.prefs}) : super(const TableSessionState());

  Future<SharedPreferences> _getPrefs() async {
    return prefs ?? await SharedPreferences.getInstance();
  }

  Future<void> initializeFromUrl({String? tenant, String? table}) async {
    final resolvedTenant = (tenant != null && tenant.trim().isNotEmpty)
        ? tenant.trim()
        : AppConfig.defaultTenantId;
    final resolvedTable = (table != null && table.trim().isNotEmpty)
        ? table.trim()
        : (state.session?.tableNumber ?? '');

    emit(state.copyWith(
      session: TableSession(
        tableNumber: resolvedTable,
        tenantId: resolvedTenant,
        startedAt: state.session?.startedAt ?? DateTime.now(),
        isManuallyEntered: false,
      ),
      isPromptOpen: false,
    ));

    final prefs = await _getPrefs();
    await prefs.setString(tenantStorageKey, resolvedTenant);
    if (resolvedTable.isNotEmpty) {
      await prefs.setString(tableStorageKey, resolvedTable);
    }
  }

  Future<void> initializeFromUri(Uri uri) async {
    final resolved = TenantUrlResolver.resolve(uri);
    await initializeFromUrl(
      tenant: resolved.tenantId,
      table: resolved.tableNumber,
    );
  }

  Future<bool> restoreSavedSession() async {
    final prefs = await _getPrefs();
    final savedTenant = prefs.getString(tenantStorageKey);
    final savedTable = prefs.getString(tableStorageKey);

    final hasTenant = savedTenant != null && savedTenant.trim().isNotEmpty;
    final hasTable = savedTable != null && savedTable.trim().isNotEmpty;

    if (hasTenant || hasTable) {
      final effectiveTenant =
          hasTenant ? savedTenant.trim() : AppConfig.defaultTenantId;
      final effectiveTable = hasTable ? savedTable.trim() : '';

      emit(state.copyWith(
        session: TableSession(
          tableNumber: effectiveTable,
          tenantId: effectiveTenant,
          startedAt: DateTime.now(),
          isManuallyEntered: false,
        ),
        isPromptOpen: false,
      ));
      return true;
    }
    return false;
  }

  Future<void> setManualTable(String tableNumber, {String? tenantId}) async {
    if (tableNumber.trim().isNotEmpty) {
      final sanitizedTable = tableNumber.trim();
      final effectiveTenant = (tenantId != null && tenantId.trim().isNotEmpty)
          ? tenantId.trim()
          : (state.session?.tenantId ?? AppConfig.defaultTenantId);

      emit(state.copyWith(
        session: TableSession(
          tableNumber: sanitizedTable,
          tenantId: effectiveTenant,
          startedAt: state.session?.startedAt ?? DateTime.now(),
          isManuallyEntered: true,
        ),
        isPromptOpen: false,
      ));

      final prefs = await _getPrefs();
      await prefs.setString(tenantStorageKey, effectiveTenant);
      await prefs.setString(tableStorageKey, sanitizedTable);
    }
  }

  Future<void> clearSession() async {
    emit(state.copyWith(clearSession: true));
    final prefs = await _getPrefs();
    await prefs.remove(tenantStorageKey);
    await prefs.remove(tableStorageKey);
  }

  void openTablePrompt() {
    emit(state.copyWith(isPromptOpen: true));
  }

  void closeTablePrompt() {
    emit(state.copyWith(isPromptOpen: false));
  }
}
