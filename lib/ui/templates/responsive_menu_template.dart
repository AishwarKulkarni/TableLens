import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/menu_item.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../molecules/bottom_nav_molecule.dart';
import '../molecules/dish_feed_header_molecule.dart';
import '../organisms/dish_feed_organism.dart';

class ResponsiveMenuTemplate extends StatelessWidget {
  final RestaurantProfile profile;
  final String tableNumber;
  final List<MenuItem> items;
  final int cartItemCount;
  final ValueChanged<MenuItem> onAddItem;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenCart;
  final VoidCallback onOpenOrders;
  final VoidCallback onCallWaiter;
  final VoidCallback onEditTable;
  final VoidCallback onRetry;
  final bool hasRefreshError;

  const ResponsiveMenuTemplate({
    super.key,
    required this.profile,
    required this.tableNumber,
    required this.items,
    required this.cartItemCount,
    required this.onAddItem,
    required this.onOpenMenu,
    required this.onOpenCart,
    required this.onOpenOrders,
    required this.onCallWaiter,
    required this.onEditTable,
    required this.onRetry,
    required this.hasRefreshError,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.menuCanvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Scaffold(
            backgroundColor: AppColors.menuSurface,
            floatingActionButton: FloatingActionButton.extended(
              onPressed: onOpenMenu,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              backgroundColor: AppColors.menuAccent,
              foregroundColor: Colors.white,
              extendedPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 0,
              ),
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedBookOpen01,
                size: 18,
              ),
              label: const Text('Menu'),
            ),
            bottomNavigationBar: BottomNavMolecule(
              destinations: [
                BottomNavDestination(
                  label: 'Orders',
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedInvoice01),
                  onTap: onOpenOrders,
                ),
                BottomNavDestination(
                  label: 'Service',
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedNotification01,
                  ),
                  onTap: onCallWaiter,
                ),
                BottomNavDestination(
                  label: 'Cart',
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedShoppingBasket01,
                  ),
                  badgeCount: cartItemCount,
                  onTap: onOpenCart,
                ),
              ],
            ),
            body: Stack(
              fit: StackFit.expand,
              children: [
                DishFeedOrganism(
                  key: ValueKey(profile.id),
                  items: items,
                  onAddItem: onAddItem,
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      DishFeedHeaderMolecule(
                        profile: profile,
                        tableNumber: tableNumber,
                        onEditTable: onEditTable,
                      ),
                      if (hasRefreshError)
                        MaterialBanner(
                          content: const Text(
                            'Couldn’t refresh the menu. Showing the last loaded menu.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: onRetry,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
