import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/application/menu_cubit.dart';
import 'package:table_lens/data/repositories/mock_menu_repository.dart';

void main() {
  group('MenuCubit', () {
    late MenuCubit menuCubit;
    late MockMenuRepository menuRepository;

    setUp(() {
      menuRepository = MockMenuRepository();
      menuCubit = MenuCubit(menuRepository);
    });

    test('initial state has initial status', () {
      expect(menuCubit.state.status, MenuStatus.initial);
      expect(menuCubit.state.categories, isEmpty);
      expect(menuCubit.state.allItems, isEmpty);
    });

    test('loadMenu fetches profile, categories, and items', () async {
      await menuCubit.loadMenu();

      expect(menuCubit.state.status, MenuStatus.loaded);
      expect(menuCubit.state.restaurant?.name, 'Kitchen 14');
      expect(menuCubit.state.categories.isNotEmpty, true);
      expect(menuCubit.state.allItems.isNotEmpty, true);
    });

    test('loadMenu with sakura-bistro fetches Japanese bistro profile, categories, and items', () async {
      await menuCubit.loadMenu(tenantId: 'sakura-bistro');

      expect(menuCubit.state.status, MenuStatus.loaded);
      expect(menuCubit.state.tenantId, 'sakura-bistro');
      expect(menuCubit.state.restaurant?.name, 'Sakura Bistro');
      expect(menuCubit.state.restaurant?.currencyCode, 'USD');
      expect(menuCubit.state.restaurant?.currencyDecimals, 2);
      expect(menuCubit.state.categories.any((c) => c.name == 'Ramen'), true);
      expect(menuCubit.state.allItems.any((i) => i.name == 'Tonkotsu Ramen'), true);
    });

    test('selectCategory filters items', () async {
      await menuCubit.loadMenu();
      final pizzaCategory = menuCubit.state.categories.firstWhere((c) => c.name == 'Pizza');

      menuCubit.selectCategory(pizzaCategory.id);
      expect(menuCubit.state.selectedCategoryId, pizzaCategory.id);

      final filtered = menuCubit.state.filteredItems;
      for (final item in filtered) {
        expect(item.categoryId, pizzaCategory.id);
      }
    });

    test('updateSearchQuery filters items across all categories', () async {
      await menuCubit.loadMenu();
      menuCubit.selectCategory(null); // clear category filter
      menuCubit.updateSearchQuery('burger');

      final filtered = menuCubit.state.filteredItems;
      expect(filtered.isNotEmpty, true);
      for (final item in filtered) {
        expect(
          item.name.toLowerCase().contains('burger') ||
              item.description.toLowerCase().contains('burger'),
          true,
        );
      }
    });
  });
}

