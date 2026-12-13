import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'app_colors.dart';

class DishThumbnailAtom extends StatelessWidget {
  final String imageUrl;

  const DishThumbnailAtom({super.key, required this.imageUrl});

  static const _placeholder = ColoredBox(
    color: AppColors.menuCanvas,
    child: Center(
      child: HugeIcon(
        icon: HugeIcons.strokeRoundedRestaurant01,
        color: AppColors.menuMuted,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: imageUrl.trim().isEmpty
          ? _placeholder
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => _placeholder,
            ),
    );
  }
}
