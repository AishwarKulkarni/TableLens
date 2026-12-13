import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/restaurant_profile.dart';
import '../../domain/entities/staff_user.dart';
import '../atoms/app_colors.dart';
import '../atoms/brand_logo_atom.dart';

enum StaffConsoleSection { kitchenQueue, serviceRequests, qrCodes }

class StaffConsoleTemplate extends StatelessWidget {
  final RestaurantProfile? profile;
  final StaffUser staffUser;
  final StaffConsoleSection activeSection;
  final int pendingServiceRequestCount;
  final ValueChanged<StaffConsoleSection> onSelectSection;
  final VoidCallback onSignOut;
  final Widget body;

  const StaffConsoleTemplate({
    super.key,
    this.profile,
    required this.staffUser,
    required this.activeSection,
    this.pendingServiceRequestCount = 0,
    required this.onSelectSection,
    required this.onSignOut,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: _buildAppBar(context, isWide: isWide),
          body: isWide
              ? Row(
                  children: [
                    _buildNavigationRail(),
                    const VerticalDivider(width: 1, color: AppColors.border),
                    Expanded(child: body),
                  ],
                )
              : body,
          bottomNavigationBar: isWide ? null : _buildBottomNavigationBar(),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context, {
    required bool isWide,
  }) {
    final restaurantName = (profile != null && profile!.name.isNotEmpty)
        ? profile!.name
        : 'TableLens Staff Console';
    final displayName = staffUser.displayName.trim().isNotEmpty
        ? staffUser.displayName.trim()
        : (staffUser.email ?? 'Staff');

    return AppBar(
      automaticallyImplyLeading: false,
      leading: ModalRoute.of(context)?.impliesAppBarDismissal == true
          ? IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.maybePop(context),
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedArrowLeft01,
                matchTextDirection: true,
              ),
            )
          : null,
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: AppColors.border),
      ),
      titleSpacing: 16,
      title: Row(
        children: [
          BrandLogoAtom(imageUrl: profile?.logoUrl, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  restaurantName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (profile != null && profile!.location.isNotEmpty)
                  Text(
                    profile!.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (isWide)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedIdVerified,
                  size: 16,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Text(
                  '$displayName • ${staffUser.role.name}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Chip(
              label: Text(
                displayName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
              backgroundColor: AppColors.primaryLight,
              side: BorderSide.none,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextButton.icon(
            key: const Key('staff-sign-out-button'),
            onPressed: onSignOut,
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedLogout01,
              size: 18,
            ),
            label: isWide ? const Text('Sign Out') : const SizedBox.shrink(),
            style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceIcon({required bool selected}) {
    final icon = HugeIcon(
      icon: selected
          ? HugeIcons.strokeRoundedNotification03
          : HugeIcons.strokeRoundedNotification01,
    );
    if (pendingServiceRequestCount <= 0) {
      return icon;
    }
    return Badge(
      label: Text('$pendingServiceRequestCount'),
      backgroundColor: AppColors.primary,
      child: icon,
    );
  }

  Widget _buildNavigationRail() {
    return NavigationRail(
      selectedIndex: activeSection.index,
      onDestinationSelected: (idx) =>
          onSelectSection(StaffConsoleSection.values[idx]),
      labelType: NavigationRailLabelType.all,
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primaryLight,
      selectedIconTheme: const IconThemeData(color: AppColors.primaryDark),
      selectedLabelTextStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppColors.primaryDark,
      ),
      unselectedLabelTextStyle: const TextStyle(
        fontSize: 12,
        color: AppColors.textSecondary,
      ),
      destinations: [
        const NavigationRailDestination(
          icon: HugeIcon(icon: HugeIcons.strokeRoundedChefHat),
          selectedIcon: HugeIcon(icon: HugeIcons.strokeRoundedChefHat),
          label: Text('Kitchen Queue'),
        ),
        NavigationRailDestination(
          icon: _buildServiceIcon(selected: false),
          selectedIcon: _buildServiceIcon(selected: true),
          label: const Text('Service Requests'),
        ),
        const NavigationRailDestination(
          icon: HugeIcon(icon: HugeIcons.strokeRoundedQrCode),
          selectedIcon: HugeIcon(icon: HugeIcons.strokeRoundedQrCode),
          label: Text('Table QR Codes'),
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar() {
    return NavigationBar(
      selectedIndex: activeSection.index,
      onDestinationSelected: (idx) =>
          onSelectSection(StaffConsoleSection.values[idx]),
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primaryLight,
      destinations: [
        const NavigationDestination(
          icon: HugeIcon(icon: HugeIcons.strokeRoundedChefHat),
          selectedIcon: HugeIcon(icon: HugeIcons.strokeRoundedChefHat),
          label: 'Kitchen Queue',
        ),
        NavigationDestination(
          icon: _buildServiceIcon(selected: false),
          selectedIcon: _buildServiceIcon(selected: true),
          label: 'Service Requests',
        ),
        const NavigationDestination(
          icon: HugeIcon(icon: HugeIcons.strokeRoundedQrCode),
          selectedIcon: HugeIcon(icon: HugeIcons.strokeRoundedQrCode),
          label: 'Table QR Codes',
        ),
      ],
    );
  }
}
