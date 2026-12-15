import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/restaurant_profile.dart';
import '../../domain/entities/staff_user.dart';
import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';
import '../atoms/brand_logo_atom.dart';
import '../organisms/staff_console_navigation_organism.dart';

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
        final navigation = StaffConsoleNavigationOrganism(
          activeSection: activeSection,
          pendingRequestCount: pendingServiceRequestCount,
          onSelectSection: onSelectSection,
          isWide: isWide,
        );

        return Scaffold(
          backgroundColor: AppColors.menuCanvas,
          appBar: _buildAppBar(context, isWide: isWide),
          body: isWide
              ? Row(
                  children: [
                    navigation,
                    const VerticalDivider(
                      width: 1,
                      color: AppColors.menuBorder,
                    ),
                    Expanded(child: body),
                  ],
                )
              : body,
          bottomNavigationBar: isWide ? null : navigation,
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
      backgroundColor: AppColors.menuSurface,
      foregroundColor: AppColors.menuInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: AppColors.menuBorder),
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
                    fontFamily: AppTypography.headingFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.menuInk,
                  ),
                ),
                if (profile != null && profile!.location.isNotEmpty)
                  Text(
                    profile!.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 11,
                      color: AppColors.menuMuted,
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
              color: AppColors.menuAccentLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.menuAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedIdVerified,
                  size: 16,
                  color: AppColors.menuAccent,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: Text(
                    '$displayName • ${staffUser.role.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.menuAccent,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Chip(
              label: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 80),
                child: Text(
                  staffUser.role.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.menuAccent,
                  ),
                ),
              ),
              backgroundColor: AppColors.menuAccentLight,
              side: BorderSide(
                color: AppColors.menuAccent.withValues(alpha: 0.3),
              ),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: isWide
              ? TextButton.icon(
                  key: const Key('staff-sign-out-button'),
                  onPressed: onSignOut,
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedLogout01,
                    size: 18,
                  ),
                  label: const Text('Sign Out'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.menuInk,
                  ),
                )
              : IconButton(
                  key: const Key('staff-sign-out-button'),
                  tooltip: 'Sign out',
                  onPressed: onSignOut,
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedLogout01,
                    color: AppColors.menuInk,
                    size: 18,
                  ),
                ),
        ),
      ],
    );
  }
}
