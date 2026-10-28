import 'package:flutter/material.dart';
import '../../../domain/models/dish.dart';
import '../../../domain/models/menu_category.dart';
import '../../../gateway/tablelens_gateway.dart';
import '../../../services/asset_file_picker.dart';
import '../../../utils/menu_pricing.dart';
import '../../../utils/uuid_generator.dart';
import '../../tablelens_gateway_scope.dart';
import 'widgets/dish_edit_drawer.dart';

/// Complete menu management for Admin Panel (/admin/menu).
class AdminMenuScreen extends StatefulWidget {
  final AssetFilePicker filePicker;

  const AdminMenuScreen({
    super.key,
    this.filePicker = const DefaultAssetFilePicker(),
  });

  @override
  State<AdminMenuScreen> createState() => _AdminMenuScreenState();
}

class _AdminMenuScreenState extends State<AdminMenuScreen> {
  bool _isLoading = true;
  String? _error;

  List<MenuCategory> _categories = [];
  List<Dish> _allDishes = [];
  String? _activeCategoryId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadMenuData();
  }

  TableLensGateway? get _gateway => TableLensGatewayScope.maybeOf(context);

  String get _currentVenueId =>
      _gateway?.authService.currentVenueId ?? 'v-demo-kitchen';

  Future<void> _loadMenuData() async {
    final gateway = _gateway;
    if (gateway == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final cats = await gateway.menuRepository.getCategories(_currentVenueId);
      final dishes = await gateway.menuRepository.getDishes(_currentVenueId);

      if (mounted) {
        setState(() {
          _categories = cats;
          _allDishes = dishes;
          if (_activeCategoryId == null ||
              !cats.any((c) => c.id == _activeCategoryId)) {
            _activeCategoryId = cats.isNotEmpty ? cats.first.id : null;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  int _countDishesForCategory(String categoryId) {
    return _allDishes.where((d) => d.categoryId == categoryId).length;
  }

  List<Dish> get _activeCategoryDishes {
    if (_activeCategoryId == null) return const [];
    return _allDishes.where((d) => d.categoryId == _activeCategoryId).toList();
  }

  MenuCategory? get _activeCategory {
    if (_activeCategoryId == null) return null;
    return _categories.where((c) => c.id == _activeCategoryId).firstOrNull;
  }

  Future<void> _handleAddCategory() async {
    final gateway = _gateway;
    if (gateway == null) return;

    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Category Name *',
            hintText: 'e.g. Desserts, Beverages',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                Navigator.of(ctx).pop(text);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      final maxSort = _categories.fold<int>(0, (max, c) => c.sortOrder > max ? c.sortOrder : max);
      final newCat = MenuCategory(
        id: UuidUtils.generate(),
        venueId: _currentVenueId,
        name: result,
        sortOrder: maxSort + 10,
      );

      await gateway.menuRepository.saveCategory(newCat);
      await _loadMenuData();
      setState(() => _activeCategoryId = newCat.id);
    }
  }

  Future<void> _handleRenameCategory(MenuCategory category) async {
    final gateway = _gateway;
    if (gateway == null) return;

    final controller = TextEditingController(text: category.name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Category Name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                Navigator.of(ctx).pop(text);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && result != category.name) {
      await gateway.menuRepository.saveCategory(category.copyWith(name: result));
      await _loadMenuData();
    }
  }

  Future<void> _handleDeleteCategory(MenuCategory category) async {
    final gateway = _gateway;
    if (gateway == null) return;

    final dishCount = _countDishesForCategory(category.id);
    if (dishCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Move or delete all dishes in this category first'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete category "${category.name}"?'),
        content: const Text(
          'This category is empty and will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await gateway.menuRepository.deleteCategory(category.id);
      await _loadMenuData();
    }
  }

  Future<void> _handleReorderCategories() async {
    final gateway = _gateway;
    if (gateway == null || _categories.length < 2) return;

    final orderedCats = List<MenuCategory>.from(_categories);

    final applied = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              title: const Text('Reorder Categories'),
              content: SizedBox(
                width: 360,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: orderedCats.length,
                  itemBuilder: (context, idx) {
                    final cat = orderedCats[idx];
                    return ListTile(
                      dense: true,
                      title: Text(cat.name),
                      subtitle: Text('Sort Order: ${(idx + 1) * 10}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: ValueKey('cat_move_up_${cat.id}'),
                            icon: const Icon(Icons.arrow_upward, size: 20),
                            onPressed: idx > 0
                                ? () {
                                    setDialogState(() {
                                      final item = orderedCats.removeAt(idx);
                                      orderedCats.insert(idx - 1, item);
                                    });
                                  }
                                : null,
                          ),
                          IconButton(
                            key: ValueKey('cat_move_down_${cat.id}'),
                            icon: const Icon(Icons.arrow_downward, size: 20),
                            onPressed: idx < orderedCats.length - 1
                                ? () {
                                    setDialogState(() {
                                      final item = orderedCats.removeAt(idx);
                                      orderedCats.insert(idx + 1, item);
                                    });
                                  }
                                : null,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Apply Order'),
                ),
              ],
            );
          },
        );
      },
    );

    if (applied == true) {
      final ids = orderedCats.map((c) => c.id).toList();
      await gateway.menuRepository.reorderCategories(_currentVenueId, ids);
      await _loadMenuData();
    }
  }

  Future<void> _handleOpenDishDrawer({Dish? dish}) async {
    final gateway = _gateway;
    if (gateway == null) return;

    final saved = await DishEditDrawer.show(
      context: context,
      dish: dish,
      venueId: _currentVenueId,
      initialCategoryId: _activeCategoryId,
      categories: _categories,
      gateway: gateway,
      filePicker: widget.filePicker,
    );

    if (saved != null) {
      await _loadMenuData();
    }
  }

  Future<void> _handleToggleAvailability(Dish dish, bool newValue) async {
    final gateway = _gateway;
    if (gateway == null) return;

    // Optimistic UI update
    setState(() {
      _allDishes = _allDishes.map((d) {
        if (d.id == dish.id) {
          return d.copyWith(isAvailable: newValue);
        }
        return d;
      }).toList();
    });

    await gateway.menuRepository.toggleDishAvailability(
      dishId: dish.id,
      isAvailable: newValue,
    );
  }

  Future<void> _handleDeleteDish(Dish dish) async {
    final gateway = _gateway;
    if (gateway == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete dish "${dish.name}"?'),
        content: const Text(
          'This dish will be removed from your menu and AR viewer immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await gateway.menuRepository.deleteDish(dish.id);
      await _loadMenuData();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Error loading menu: $_error', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            FilledButton(onPressed: _loadMenuData, child: const Text('Retry')),
          ],
        ),
      );
    }

    final activeCat = _activeCategory;
    final activeDishes = _activeCategoryDishes;
    final activeDishesCount = activeCat != null ? _countDishesForCategory(activeCat.id) : 0;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Top action bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Menu Management',
                              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Organize categories, configure dish details, prices, and 3D AR assets',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            key: const ValueKey('add_category_btn'),
                            icon: const Icon(Icons.create_new_folder, size: 18),
                            label: const Text('Add Category'),
                            onPressed: _handleAddCategory,
                          ),
                          const SizedBox(width: 12),
                          FilledButton.icon(
                            key: const ValueKey('add_new_dish_btn'),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('New Dish'),
                            onPressed: _categories.isNotEmpty
                                ? () => _handleOpenDishDrawer()
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Category horizontal tab bar
                  Row(
                    children: [
                      const Text(
                        'CATEGORIES:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _categories.map((c) {
                              final isSelected = c.id == _activeCategoryId;
                              final count = _countDishesForCategory(c.id);
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ActionChip(
                                  avatar: const Icon(Icons.drag_indicator, size: 14),
                                  label: Text('${c.name} ($count)'),
                                  backgroundColor: isSelected ? Colors.orange.shade100 : null,
                                  side: BorderSide(
                                    color: isSelected ? Colors.orange : Colors.grey.shade300,
                                  ),
                                  onPressed: () {
                                    setState(() => _activeCategoryId = c.id);
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        key: const ValueKey('reorder_categories_btn'),
                        tooltip: 'Reorder Categories',
                        icon: const Icon(Icons.swap_vert),
                        onPressed: _categories.length > 1 ? _handleReorderCategories : null,
                      ),
                    ],
                  ),
                  const Divider(height: 32),

                  // Active category header & actions
                  if (activeCat != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Showing $activeDishesCount ${activeDishesCount == 1 ? 'dish' : 'dishes'} in "${activeCat.name}"',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        Row(
                          children: [
                            IconButton(
                              key: const ValueKey('rename_category_btn'),
                              tooltip: 'Rename Category',
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: () => _handleRenameCategory(activeCat),
                            ),
                            Tooltip(
                              message: activeDishesCount > 0
                                  ? 'Move or delete all dishes in this category first'
                                  : 'Delete empty category',
                              child: IconButton(
                                key: const ValueKey('delete_category_btn'),
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: activeDishesCount > 0 ? Colors.grey : Colors.red,
                                ),
                                onPressed: () => _handleDeleteCategory(activeCat),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          // Dishes list for active category
          if (_categories.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text('No categories created yet. Click "+ Add Category" to start.'),
              ),
            )
          else if (activeDishes.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text('No dishes in this category yet. Click "+ New Dish" to add one.'),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final dish = activeDishes[index];
                    return _buildDishCard(dish);
                  },
                  childCount: activeDishes.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDishCard(Dish dish) {
    return Card(
      key: ValueKey('dish_card_${dish.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: dish.isAvailable ? 1.0 : 0.6,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag indicator icon
              const Icon(Icons.drag_indicator, color: Colors.grey, size: 20),
              const SizedBox(width: 12),

              // Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                  ),
                  child: dish.photoPath != null
                      ? Image.network(
                          _gateway?.storageService.getAssetPublicUrl(
                                bucket: 'dish-photos',
                                path: dish.photoPath!,
                              ) ??
                              '',
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.restaurant,
                            color: Colors.grey,
                            size: 28,
                          ),
                        )
                      : const Icon(Icons.restaurant, color: Colors.grey, size: 28),
                ),
              ),
              const SizedBox(width: 16),

              // Dish details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          dish.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        if (!dish.isAvailable)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Sold Out',
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (dish.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        dish.description,
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          MenuPricing.formatCurrency(dish.priceInPaise),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),

                        // GLB Badge
                        if (dish.modelGlbPath != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              border: Border.all(color: Colors.green.shade400),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.view_in_ar, size: 12, color: Colors.green),
                                SizedBox(width: 4),
                                Text(
                                  'GLB',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // USDZ Badge
                        if (dish.modelUsdzPath != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              border: Border.all(color: Colors.blue.shade400),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.apple, size: 12, color: Colors.blue),
                                SizedBox(width: 4),
                                Text(
                                  'USDZ',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Availability Switch and Action Buttons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Available:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(width: 4),
                      Switch(
                        key: ValueKey('dish_avail_switch_${dish.id}'),
                        value: dish.isAvailable,
                        onChanged: (val) => _handleToggleAvailability(dish, val),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    key: ValueKey('edit_dish_btn_${dish.id}'),
                    icon: const Icon(Icons.edit, size: 18),
                    tooltip: 'Edit Dish',
                    onPressed: () => _handleOpenDishDrawer(dish: dish),
                  ),
                  IconButton(
                    key: ValueKey('delete_dish_btn_${dish.id}'),
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    tooltip: 'Delete Dish',
                    onPressed: () => _handleDeleteDish(dish),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
