import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'app_colors.dart';

class BrandLogoAtom extends StatelessWidget {
  final String? imageUrl;
  final double size;

  const BrandLogoAtom({super.key, this.imageUrl, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: (imageUrl != null && imageUrl!.isNotEmpty)
            ? Image.network(
                imageUrl!,
                key: const Key('brand-logo-image'),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackPlaceholder(size),
              )
            : _fallbackPlaceholder(size),
      ),
    );
  }

  Widget _fallbackPlaceholder(double size) {
    return Container(
      color: AppColors.menuSurface,
      padding: EdgeInsets.all(size * 0.12),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedRestaurant01,
              size: size * 0.35,
              color: AppColors.menuAccent,
            ),
            const SizedBox(height: 2),
            Text(
              'RESTO LOGO',
              style: TextStyle(
                fontSize: size * 0.11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
                color: AppColors.menuInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
