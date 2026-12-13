import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../atoms/app_colors.dart';

class MenuBottomNavMolecule extends StatelessWidget {
  final int cartBadgeCount;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenCart;
  final VoidCallback onCallWaiter;

  const MenuBottomNavMolecule({
    super.key,
    required this.cartBadgeCount,
    required this.onOpenOrders,
    required this.onOpenCart,
    required this.onCallWaiter,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(color: AppColors.menuSurface),
        child: Row(
          children: [
            _destination(
              'Orders',
              const HugeIcon(icon: HugeIcons.strokeRoundedInvoice01),
              onOpenOrders,
            ),
            _destination(
              'Service',
              const HugeIcon(icon: HugeIcons.strokeRoundedNotification01),
              onCallWaiter,
            ),
            _destination(
              'Cart',
              Badge.count(
                count: cartBadgeCount,
                isLabelVisible: cartBadgeCount > 0,
                backgroundColor: AppColors.menuAccent,
                child: const HugeIcon(
                  icon: HugeIcons.strokeRoundedShoppingBasket01,
                ),
              ),
              onOpenCart,
            ),
          ],
        ),
      ),
    );
  }

  Widget _destination(String label, Widget icon, VoidCallback onTap) {
    return Expanded(
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(foregroundColor: AppColors.menuInk),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [icon, const SizedBox(height: 2), Text(label)],
        ),
      ),
    );
  }
}
