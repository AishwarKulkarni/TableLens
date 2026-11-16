import 'package:flutter/material.dart';
import '../../domain/entities/menu_category.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../molecules/menu_bottom_nav_molecule.dart';
import '../organisms/category_bar_organism.dart';
import '../organisms/food_card_organism.dart';
import '../organisms/hero_header_organism.dart';
import '../organisms/menu_card_carousel_organism.dart';

class ResponsiveMenuTemplate extends StatefulWidget {
  final RestaurantProfile profile;
  final String tableNumber;
  final List<MenuCategory> categories;
  final String? selectedCategoryId;
  final List<MenuItem> items;
  final int cartItemCount;
  final double cartTotalAmount;
  final TextEditingController searchController;
  final ValueChanged<String> onSelectCategory;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final Function(MenuItem item) onAddItem;
  final Function(MenuItem item) onInfoItem;
  final VoidCallback onOpenCart;
  final VoidCallback onCallWaiter;
  final VoidCallback onEditTable;

  const ResponsiveMenuTemplate({
    super.key,
    required this.profile,
    required this.tableNumber,
    required this.categories,
    required this.selectedCategoryId,
    required this.items,
    required this.cartItemCount,
    required this.cartTotalAmount,
    required this.searchController,
    required this.onSelectCategory,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onAddItem,
    required this.onInfoItem,
    required this.onOpenCart,
    required this.onCallWaiter,
    required this.onEditTable,
  });

  @override
  State<ResponsiveMenuTemplate> createState() =>
      _ResponsiveMenuTemplateState();
}

class _ResponsiveMenuTemplateState extends State<ResponsiveMenuTemplate> {
  bool _isSearchActive = false;
  BottomNavSlot _activeSlot = BottomNavSlot.menu;

  void _onBottomNavTap(BottomNavSlot slot) {
    setState(() => _activeSlot = slot);
    switch (slot) {
      case BottomNavSlot.cart:
        widget.onOpenCart();
      case BottomNavSlot.waiter:
        widget.onCallWaiter();
      case BottomNavSlot.session:
        widget.onEditTable();
      case BottomNavSlot.menu:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 768;
        final gridCrossAxisCount = isDesktop ? 4 : 2;
        const double gridAspectRatio = 0.88;

        return Scaffold(
          backgroundColor: AppColors.background,
          bottomNavigationBar: isDesktop
              ? null
              : MenuBottomNavMolecule(
                  activeSlot: _activeSlot,
                  cartBadgeCount: widget.cartItemCount,
                  onSlotTap: _onBottomNavTap,
                ),
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 1040 : 480,
              ),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: HeroHeaderOrganism(
                      profile: widget.profile,
                      restaurantName: widget.profile.name,
                      isSearchActive: _isSearchActive,
                      searchController: widget.searchController,
                      onSearchChanged: widget.onSearchChanged,
                      onSearchClear: widget.onSearchClear,
                      onSearchToggle: () => setState(
                          () => _isSearchActive = !_isSearchActive),
                      onEditTable: widget.onEditTable,
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  SliverToBoxAdapter(
                    child: CategoryBarOrganism(
                      categories: widget.categories,
                      selectedCategoryId: widget.selectedCategoryId,
                      onSelectCategory: widget.onSelectCategory,
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  if (isDesktop)
                    widget.items.isEmpty
                        ? const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Text(
                                  'No dishes found in this category.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : SliverPadding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: gridCrossAxisCount,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                childAspectRatio: gridAspectRatio,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final item = widget.items[index];
                                  return FoodCardOrganism(
                                    item: item,
                                    onAdd: () => widget.onAddItem(item),
                                    onInfo: () => widget.onInfoItem(item),
                                  );
                                },
                                childCount: widget.items.length,
                              ),
                            ),
                          )
                  else
                    SliverToBoxAdapter(
                      child: MenuCardCarouselOrganism(
                        items: widget.items,
                        onDetails: widget.onInfoItem,
                        onAddItem: widget.onAddItem,
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
