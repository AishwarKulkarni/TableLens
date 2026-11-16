import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/favorites_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FavoritesCubit', () {
    late FavoritesCubit cubit;

    setUp(() {
      SharedPreferences.setMockInitialValues({
        'table_lens_favorites_14': ['item-veggie-bowl'],
      });
      cubit = FavoritesCubit('14');
    });

    tearDown(() {
      cubit.close();
    });

    test('loads initial favorites for table session', () async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(cubit.state.isFavorited('item-veggie-bowl'), true);
      expect(cubit.state.isFavorited('other-item'), false);
    });

    test('toggles favorite status correctly', () async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      
      await cubit.toggle('item-new');
      expect(cubit.state.isFavorited('item-new'), true);

      await cubit.toggle('item-new');
      expect(cubit.state.isFavorited('item-new'), false);
    });
  });
}
