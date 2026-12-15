import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../atoms/app_colors.dart';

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
          fontWeight: FontWeight.w700,
          color: AppColors.menuAccent,
        ),
        unselectedLabelTextStyle: const TextStyle(color: AppColors.menuMuted),
        destinations: [
          for (final section in StaffConsoleSection.values)
            NavigationRailDestination(
              icon: _icon(section),
              label: Text(section.label),
            ),
        ],
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.menuBorder)),
      ),
      child: NavigationBar(
        height: 68,
        selectedIndex: activeSection.index,
        onDestinationSelected: _select,
        backgroundColor: AppColors.menuSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.menuAccentLight,
        destinations: [
          for (final section in StaffConsoleSection.values)
            NavigationDestination(
              icon: _icon(section),
              label: section.compactLabel,
              tooltip: section.label,
            ),
        ],
      ),
    );
  }
}
