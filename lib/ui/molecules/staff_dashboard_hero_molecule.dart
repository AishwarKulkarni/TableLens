import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';

class StaffDashboardHeroMolecule extends StatelessWidget {
  const StaffDashboardHeroMolecule({
    super.key,
    required this.activeRoundCount,
    required this.activeTableCount,
    required this.onOpenKitchen,
  });

  final int? activeRoundCount;
  final int? activeTableCount;
  final VoidCallback onOpenKitchen;

  @override
  Widget build(BuildContext context) {
    final activeTables = activeTableCount;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.menuAccent, Color(0xFF713021)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Active order rounds',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.menuAccentLight,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              activeRoundCount?.toString() ?? '—',
              style: const TextStyle(
                fontFamily: AppTypography.headingFamily,
                fontSize: 52,
                height: 1.1,
                color: AppColors.menuSurface,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                if (activeTables != null)
                  Text(
                    '$activeTables ${activeTables == 1 ? 'table' : 'tables'} with open orders',
                    style: const TextStyle(color: AppColors.menuAccentLight),
                  ),
                FilledButton.icon(
                  onPressed: onOpenKitchen,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.menuSurface,
                    foregroundColor: AppColors.menuAccent,
                  ),
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedChefHat,
                    size: 18,
                  ),
                  label: const Text('Open kitchen queue'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
