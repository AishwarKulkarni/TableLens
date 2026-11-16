import 'package:flutter/material.dart';
import 'app_colors.dart';

class FavoriteButtonAtom extends StatelessWidget {
  final bool isFavorited;
  final VoidCallback onTap;
  final double size;

  const FavoriteButtonAtom({
    super.key,
    required this.isFavorited,
    required this.onTap,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isFavorited ? AppColors.primary : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          isFavorited ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isFavorited ? Colors.white : AppColors.primary,
          size: size * 0.5,
        ),
      ),
    );
  }
}
