import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/menu_category.dart';
import '../domain/entities/menu_item.dart';
import '../domain/entities/restaurant_profile.dart';
import '../domain/repositories/menu_repository.dart';

enum MenuStatus { initial, loading, loaded, error }

typedef MenuSection = ({String? categoryId, String name, List<MenuItem> items});

class MenuState extends Equatable {
  final MenuStatus status;
  final String? tenantId;
  final RestaurantProfile? restaurant;
  final List<MenuCategory> categories;
  final List<MenuItem> allItems;
  final String? selectedCategoryId;
  final String searchQuery;
  final String? errorMessage;

  const MenuState({
    this.status = MenuStatus.initial,
    this.tenantId,
    this.restaurant,
    this.categories = const [],
    this.allItems = const [],
    this.selectedCategoryId,
    this.searchQuery = '',
    this.errorMessage,
  });

  List<MenuItem> get filteredItems {
    var items = allItems;
    final query = searchQuery.toLowerCase().trim();
    if (query.isEmpty &&
        selectedCategoryId != null &&
        selectedCategoryId!.isNotEmpty) {
      items = items.where((i) => i.categoryId == selectedCategoryId).toList();
    }
    if (query.isNotEmpty) {
      items = items
          .where(
            (i) =>
                i.name.toLowerCase().contains(query) ||
                i.description.toLowerCase().contains(query),
          )
          .toList();
    }
    return items;
  }

  List<MenuSection> get sections {
    final itemsByCategory = <String, List<MenuItem>>{};
    for (final item in allItems) {
      itemsByCategory.putIfAbsent(item.categoryId, () => []).add(item);
    }

    final sections = <MenuSection>[];
    for (final category in categories) {
      final items = itemsByCategory.remove(category.id);
      if (items != null) {
        sections.add((
          categoryId: category.id,
          name: category.name,
          items: items,
        ));
      }
    }

    if (itemsByCategory.isNotEmpty) {
      sections.add((
        categoryId: null,
        name: 'Other items',
        items: allItems
            .where((item) => itemsByCategory.containsKey(item.categoryId))
            .toList(),
      ));
    }
    return sections;
  }

  MenuState copyWith({
    MenuStatus? status,
    String? tenantId,
    RestaurantProfile? restaurant,
    List<MenuCategory>? categories,
    List<MenuItem>? allItems,
    String? selectedCategoryId,
    bool clearSelectedCategory = false,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MenuState(
      status: status ?? this.status,
      tenantId: tenantId ?? this.tenantId,
      restaurant: restaurant ?? this.restaurant,
      categories: categories ?? this.categories,
      allItems: allItems ?? this.allItems,
      selectedCategoryId: clearSelectedCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    tenantId,
    restaurant,
    categories,
    allItems,
    selectedCategoryId,
    searchQuery,
    errorMessage,
  ];
}

class MenuCubit extends Cubit<MenuState> {
  final MenuRepository _menuRepository;
  int _loadGeneration = 0;

  MenuCubit(this._menuRepository) : super(const MenuState());

  Future<void> loadMenu({String? tenantId}) async {
    final generation = ++_loadGeneration;
    emit(state.copyWith(status: MenuStatus.loading, clearError: true));
    try {
      final restaurant = await _menuRepository.getRestaurantProfile(
        tenantId: tenantId,
      );
      final categories = await _menuRepository.getCategories(
        tenantId: tenantId,
      );
      final items = await _menuRepository.getMenuItems(tenantId: tenantId);
      if (isClosed || generation != _loadGeneration) return;

      final resolvedTenant = tenantId ?? restaurant.id;
      final keepingCategory =
          state.tenantId == resolvedTenant &&
          (state.selectedCategoryId == null ||
              categories.any(
                (category) => category.id == state.selectedCategoryId,
              ));
      final category = keepingCategory
          ? state.selectedCategoryId
          : categories.firstOrNull?.id;

      emit(
        state.copyWith(
          status: MenuStatus.loaded,
          tenantId: resolvedTenant,
          restaurant: restaurant,
          categories: categories,
          allItems: items,
          selectedCategoryId: category,
          clearSelectedCategory: category == null,
          clearError: true,
        ),
      );
    } catch (e) {
      if (isClosed || generation != _loadGeneration) return;
      emit(
        state.copyWith(status: MenuStatus.error, errorMessage: e.toString()),
      );
    }
  }

  void selectCategory(String? categoryId) {
    if (categoryId == null || state.selectedCategoryId == categoryId) {
      emit(state.copyWith(clearSelectedCategory: true));
    } else {
      emit(state.copyWith(selectedCategoryId: categoryId));
    }
  }

  void updateSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void clearSearch() {
    emit(state.copyWith(searchQuery: ''));
  }
}
