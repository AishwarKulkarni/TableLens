import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/table_session_cubit.dart';
import 'package:table_lens/core/config/app_config.dart';

void main() {
  group('TableSessionCubit', () {
    late TableSessionCubit cubit;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      cubit = TableSessionCubit();
    });

    tearDown(() {
      cubit.close();
    });

    test('initial state has default saffron-spice tenant and no table', () {
      expect(cubit.state.hasTable, false);
      expect(cubit.state.tableNumber, '');
      expect(cubit.state.tenantId, AppConfig.defaultTenantId);
      expect(cubit.state.tenantId, 'saffron-spice');
      expect(cubit.state.isPromptOpen, false);
    });

    test('initializeFromUrl falls back to default tenant when tenant is not passed', () async {
      await cubit.initializeFromUrl(table: '14');

      expect(cubit.state.hasTable, true);
      expect(cubit.state.tableNumber, '14');
      expect(cubit.state.tenantId, AppConfig.defaultTenantId);
      expect(cubit.state.session?.isManuallyEntered, false);

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(TableSessionCubit.tenantStorageKey),
        AppConfig.defaultTenantId,
      );
      expect(prefs.getString(TableSessionCubit.tableStorageKey), '14');
    });

    test('initializeFromUrl binds explicit tenant and table', () async {
      await cubit.initializeFromUrl(tenant: 'saffron-spice', table: '4');

      expect(cubit.state.hasTable, true);
      expect(cubit.state.tableNumber, '4');
      expect(cubit.state.tenantId, 'saffron-spice');
      expect(cubit.state.session?.isManuallyEntered, false);
    });

    test('initializeFromUrl with empty tenant falls back to default tenant', () async {
      await cubit.initializeFromUrl(tenant: '   ', table: '8');

      expect(cubit.state.tenantId, AppConfig.defaultTenantId);
      expect(cubit.state.tableNumber, '8');
    });

    test('initializeFromUri parses table-first uri parameters to saffron-spice', () async {
      final uri = Uri.parse('https://tablelens.com/?table=9');
      await cubit.initializeFromUri(uri);

      expect(cubit.state.tenantId, 'saffron-spice');
      expect(cubit.state.tableNumber, '9');
      expect(cubit.state.hasTable, true);
    });

    test('setManualTable marks session as manual and preserves active tenantId', () async {
      await cubit.initializeFromUrl(tenant: 'saffron-spice');
      await cubit.setManualTable('42');

      expect(cubit.state.hasTable, true);
      expect(cubit.state.tableNumber, '42');
      expect(cubit.state.tenantId, 'saffron-spice');
      expect(cubit.state.session?.isManuallyEntered, true);
    });

    test('restoreSavedSession restores cached session from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        TableSessionCubit.tenantStorageKey: 'saffron-spice',
        TableSessionCubit.tableStorageKey: '7',
      });

      final freshCubit = TableSessionCubit();
      final restored = await freshCubit.restoreSavedSession();

      expect(restored, true);
      expect(freshCubit.state.hasTable, true);
      expect(freshCubit.state.tenantId, 'saffron-spice');
      expect(freshCubit.state.tableNumber, '7');

      await freshCubit.close();
    });

    test('restoreSavedSession returns false when no cached session exists', () async {
      SharedPreferences.setMockInitialValues({});

      final freshCubit = TableSessionCubit();
      final restored = await freshCubit.restoreSavedSession();

      expect(restored, false);
      expect(freshCubit.state.hasTable, false);
      expect(freshCubit.state.tenantId, AppConfig.defaultTenantId);

      await freshCubit.close();
    });

    test('clearSession clears session state and removes persisted keys', () async {
      await cubit.initializeFromUrl(tenant: 'saffron-spice', table: '5');
      expect(cubit.state.hasTable, true);

      await cubit.clearSession();

      expect(cubit.state.hasTable, false);
      expect(cubit.state.tableNumber, '');
      expect(cubit.state.tenantId, AppConfig.defaultTenantId);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(TableSessionCubit.tenantStorageKey), false);
      expect(prefs.containsKey(TableSessionCubit.tableStorageKey), false);
    });

    test('openTablePrompt and closeTablePrompt toggle dialog state', () {
      cubit.openTablePrompt();
      expect(cubit.state.isPromptOpen, true);

      cubit.closeTablePrompt();
      expect(cubit.state.isPromptOpen, false);
    });
  });
}
