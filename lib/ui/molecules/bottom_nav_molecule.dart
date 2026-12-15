import 'package:flutter/material.dart';

import '../atoms/app_colors.dart';

class BottomNavDestination {
  final String label;
  final Widget icon;
  final VoidCallback onTap;
  final int badgeCount;
  final String? tooltip;

  const BottomNavDestination({
    required this.label,
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
    this.tooltip,
  });
}

class BottomNavMolecule extends StatelessWidget {
  final List<BottomNavDestination> destinations;
  final int? selectedIndex;

  const BottomNavMolecule({
    super.key,
    required this.destinations,
    this.selectedIndex,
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
            for (final (index, destination) in destinations.indexed)
              Expanded(
                child: _buildDestination(
                  destination,
                  selected: selectedIndex == null
                      ? null
                      : selectedIndex == index,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestination(
    BottomNavDestination destination, {
    bool? selected,
  }) {
    final foreground = selected == true
        ? AppColors.menuAccent
        : AppColors.menuInk;
    final button = Semantics(
      selected: selected,
      child: TextButton(
        onPressed: destination.onTap,
        style: TextButton.styleFrom(foregroundColor: foreground),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (destination.badgeCount > 0)
              Badge.count(
                count: destination.badgeCount,
                backgroundColor: AppColors.menuAccent,
                child: destination.icon,
              )
            else
              destination.icon,
            const SizedBox(height: 2),
            Text(destination.label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
    final tooltip = destination.tooltip;
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}
