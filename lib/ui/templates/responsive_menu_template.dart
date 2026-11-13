import 'package:flutter/material.dart';
import '../../domain/entities/menu_category.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../molecules/search_bar_molecule.dart';
import '../organisms/category_bar_organism.dart';
import '../organisms/food_card_organism.dart';
import '../organisms/hero_header_organism.dart';

class ResponsiveMenuTemplate extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 768;
        final gridCrossAxisCount = isDesktop ? 4 : 2;
        final double gridAspectRatio = isDesktop ? 0.95 : 0.88;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 1040 : 480,
              ),
              child: Stack(
                children: [
                  CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: HeroHeaderOrganism(
                          profile: profile,
                          tableNumber: tableNumber,
                          onCallWaiter: onCallWaiter,
                          onEditTable: onEditTable,
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 16),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: SearchBarMolecule(
                            controller: searchController,
                            onChanged: onSearchChanged,
                            onClear: onSearchClear,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 16),
                      ),
                      SliverToBoxAdapter(
                        child: CategoryBarOrganism(
                          categories: categories,
                          selectedCategoryId: selectedCategoryId,
                          onSelectCategory: onSelectCategory,
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 16),
                      ),
                      if (items.isEmpty)
                        const SliverToBoxAdapter(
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
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverGrid(
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: gridCrossAxisCount,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              childAspectRatio: gridAspectRatio,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final item = items[index];
                                return FoodCardOrganism(
                                  item: item,
                                  onAdd: () => onAddItem(item),
                                  onInfo: () => onInfoItem(item),
                                );
                              },
                              childCount: items.length,
                            ),
                          ),
                        ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 90),
                      ),
                    ],
                  ),
                  if (cartItemCount > 0)
                    Positioned(
                      bottom: 20,
                      left: 16,
                      right: 16,
                      child: isDesktop
                          ? Align(
                              alignment: Alignment.bottomRight,
                              child: _buildDesktopFloatingCartButton(),
                            )
                          : _buildMobileBottomCartBar(),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMobileBottomCartBar() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onOpenCart,
            borderRadius: BorderRadius.circular(30),
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Go to cart',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$cartItemCount',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopFloatingCartButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenCart,
        customBorder: const CircleBorder(),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(
                Icons.shopping_cart_outlined,
                color: Colors.white,
                size: 26,
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$cartItemCount',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
