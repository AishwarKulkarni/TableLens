import 'package:flutter/material.dart';
import '../atoms/app_colors.dart';

enum BottomNavSlot { menu, cart, waiter, session }

class MenuBottomNavMolecule extends StatelessWidget {
  final BottomNavSlot activeSlot;
  final int cartBadgeCount;
  final ValueChanged<BottomNavSlot> onSlotTap;

  const MenuBottomNavMolecule({
    super.key,
    required this.activeSlot,
    required this.cartBadgeCount,
    required this.onSlotTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            icon: Icons.menu_book_outlined,
            activeIcon: Icons.menu_book,
            slot: BottomNavSlot.menu,
            activeSlot: activeSlot,
            onTap: onSlotTap,
          ),
          _BadgedNavItem(
            icon: Icons.room_service_outlined,
            activeIcon: Icons.room_service,
            slot: BottomNavSlot.cart,
            activeSlot: activeSlot,
            badgeCount: cartBadgeCount,
            onTap: onSlotTap,
          ),
          _NavItem(
            icon: Icons.notifications_none_rounded,
            activeIcon: Icons.notifications_rounded,
            slot: BottomNavSlot.waiter,
            activeSlot: activeSlot,
            onTap: onSlotTap,
          ),
          _NavItem(
            icon: Icons.tune_rounded,
            activeIcon: Icons.tune_rounded,
            slot: BottomNavSlot.session,
            activeSlot: activeSlot,
            onTap: onSlotTap,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final BottomNavSlot slot;
  final BottomNavSlot activeSlot;
  final ValueChanged<BottomNavSlot> onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.slot,
    required this.activeSlot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = slot == activeSlot;
    return GestureDetector(
      onTap: () => onTap(slot),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppColors.primary : AppColors.textMuted,
              size: 24,
            ),
            const SizedBox(height: 2),
            if (isActive)
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BadgedNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final BottomNavSlot slot;
  final BottomNavSlot activeSlot;
  final int badgeCount;
  final ValueChanged<BottomNavSlot> onTap;

  const _BadgedNavItem({
    required this.icon,
    required this.activeIcon,
    required this.slot,
    required this.activeSlot,
    required this.badgeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = slot == activeSlot;
    return GestureDetector(
      onTap: () => onTap(slot),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isActive ? activeIcon : icon,
                  color: isActive ? AppColors.primary : AppColors.textMuted,
                  size: 24,
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                      ),
                      child: Center(
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            if (isActive)
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
