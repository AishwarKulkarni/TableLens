import 'package:flutter/material.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';

class HeaderInfoMolecule extends StatelessWidget {
  final RestaurantProfile profile;

  const HeaderInfoMolecule({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          profile.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                profile.location,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildBadge(Icons.check_circle_outline, 'Verified Kitchen'),
            const SizedBox(width: 8),
            _buildBadge(Icons.workspace_premium_outlined, 'Top Rated'),
          ],
        ),
      ],
    );
  }

  Widget _buildBadge(IconData icon, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
        child: Icon(
          icon,
          size: 14,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
