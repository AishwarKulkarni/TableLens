import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';
import '../molecules/bottom_nav_molecule.dart';

enum StaffConsoleSection {
  dashboard('Overview', 'Overview', HugeIcons.strokeRoundedDashboardSquare01),
  kitchenQueue('Kitchen Queue', 'Kitchen', HugeIcons.strokeRoundedChefHat),
  serviceRequests(
    'Service Requests',
    'Requests',
    HugeIcons.strokeRoundedNotification01,
  ),
  qrCodes('Table QR Codes', 'QR codes', HugeIcons.strokeRoundedQrCode);

  const StaffConsoleSection(this.label, this.compactLabel, this.icon);

  final String label;
  final String compactLabel;
  final List<List<dynamic>> icon;
}

class StaffConsoleNavigationOrganism extends StatelessWidget {
  const StaffConsoleNavigationOrganism({
    super.key,
    required this.activeSection,
    required this.pendingRequestCount,
    required this.onSelectSection,
    required this.isWide,
  });

  final StaffConsoleSection activeSection;
  final int pendingRequestCount;
  final ValueChanged<StaffConsoleSection> onSelectSection;
  final bool isWide;

  Widget _icon(StaffConsoleSection section) {
    final icon = HugeIcon(
      icon: section.icon,
      color: activeSection == section
          ? AppColors.menuAccent
          : AppColors.menuMuted,
    );
    if (section != StaffConsoleSection.serviceRequests ||
        pendingRequestCount == 0) {
      return icon;
    }

    return Badge.count(
      count: pendingRequestCount,
      backgroundColor: AppColors.menuAccent,
      child: icon,
    );
  }

  void _select(int index) => onSelectSection(StaffConsoleSection.values[index]);

  @override
  Widget build(BuildContext context) {
    if (isWide) {
      return NavigationRail(
        extended: true,
        minExtendedWidth: 192,
        scrollable: true,
        groupAlignment: -1,
        leading: const SizedBox(height: 16),
        selectedIndex: activeSection.index,
        onDestinationSelected: _select,
        backgroundColor: AppColors.menuSurface,
        indicatorColor: AppColors.menuAccentLight,
        selectedLabelTextStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontWeight: FontWeight.w700,
          color: AppColors.menuAccent,
        ),
        unselectedLabelTextStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          color: AppColors.menuMuted,
        ),
        destinations: [
          for (final section in StaffConsoleSection.values)
            NavigationRailDestination(
              icon: _icon(section),
              label: Text(section.label),
            ),
        ],
      );
    }

    return BottomNavMolecule(
      selectedIndex: activeSection.index,
      destinations: [
        for (final section in StaffConsoleSection.values)
          BottomNavDestination(
            label: section.compactLabel,
            icon: HugeIcon(icon: section.icon),
            tooltip: section.label,
            badgeCount: section == StaffConsoleSection.serviceRequests
                ? pendingRequestCount
                : 0,
            onTap: () => onSelectSection(section),
          ),
      ],
    );
  }
}
