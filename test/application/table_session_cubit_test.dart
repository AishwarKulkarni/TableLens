import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/table_session_cubit.dart';

void main() {
  group('TableSessionCubit', () {
    late TableSessionCubit cubit;

    setUp(() {
      cubit = TableSessionCubit();
    });

    test('initial state has no table', () {
      expect(cubit.state.hasTable, false);
      expect(cubit.state.tableNumber, '');
      expect(cubit.state.isPromptOpen, false);
    });

    test('initializeFromUrl sets table number', () {
      cubit.initializeFromUrl('14');
      expect(cubit.state.hasTable, true);
      expect(cubit.state.tableNumber, '14');
      expect(cubit.state.session?.isManuallyEntered, false);
    });

    test('setManualTable marks session as manual', () {
      cubit.setManualTable('42');
      expect(cubit.state.hasTable, true);
      expect(cubit.state.tableNumber, '42');
      expect(cubit.state.session?.isManuallyEntered, true);
    });

    test('openTablePrompt and closeTablePrompt toggle dialog state', () {
      cubit.openTablePrompt();
      expect(cubit.state.isPromptOpen, true);

      cubit.closeTablePrompt();
      expect(cubit.state.isPromptOpen, false);
    });
  });
}

