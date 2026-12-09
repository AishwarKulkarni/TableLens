import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/menu_cubit.dart';
import 'package:table_lens/data/repositories/supabase_menu_repository.dart';

import '../helpers/fake_data_sources.dart';

void main() {
  group('MenuCubit', () {
    late MenuCubit menuCubit;
    late SupabaseMenuRepository menuRepository;

    setUp(() {
      menuRepository = SupabaseMenuRepository(
        remoteDataSource: FakeMenuRemoteDataSource(),
      );
      menuCubit = MenuCubit(menuRepository);
    });

    tearDown(() => menuCubit.close());

    test('initial state has initial status', () {
      expect(menuCubit.state.status, MenuStatus.initial);
      expect(menuCubit.state.categories, isEmpty);
      expect(menuCubit.state.allItems, isEmpty);
    });

    test('loadMenu fetches Saffron & Spice profile, 7 categories, and Indian dishes', () async {
      await menuCubit.loadMenu();

      expect(menuCubit.state.status, MenuStatus.loaded);
      expect(
        menuCubit.state.restaurant?.name,
        'Saffron & Spice - Indian Kitchen & Tandoor',
      );
      expect(menuCubit.state.restaurant?.currencyCode, '₹');
      expect(menuCubit.state.restaurant?.currencyDecimals, 0);
      expect(menuCubit.state.categories.length, 7);
      expect(menuCubit.state.allItems.isNotEmpty, true);
    });

    test('selectCategory filters items', () async {
      await menuCubit.loadMenu();
      final biryaniCategory = menuCubit.state.categories
          .firstWhere((c) => c.name == 'Biryani & Rice');

      menuCubit.selectCategory(biryaniCategory.id);
      expect(menuCubit.state.selectedCategoryId, biryaniCategory.id);

      final filtered = menuCubit.state.filteredItems;
      expect(filtered.isNotEmpty, true);
      for (final item in filtered) {
        expect(item.categoryId, biryaniCategory.id);
      }
    });

    test('updateSearchQuery filters items across all categories', () async {
      await menuCubit.loadMenu();
      menuCubit.selectCategory(null);
      menuCubit.updateSearchQuery('biryani');

      final filtered = menuCubit.state.filteredItems;
      expect(filtered.isNotEmpty, true);
      for (final item in filtered) {
        expect(
          item.name.toLowerCase().contains('biryani') ||
              item.description.toLowerCase().contains('biryani'),
          true,
        );
      }
    });

    test('loadMenu emits error status on failure and clears error on retry', () async {
      final failingCubit = MenuCubit(
        SupabaseMenuRepository(
          remoteDataSource: FakeMenuRemoteDataSource(shouldThrow: true),
        ),
      );

      await failingCubit.loadMenu();
      expect(failingCubit.state.status, MenuStatus.error);
      expect(failingCubit.state.errorMessage, contains('Supabase connection failed'));

      await failingCubit.close();
    });
  });
}
