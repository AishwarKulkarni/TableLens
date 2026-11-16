import 'package:flutter/material.dart';
import '../atoms/app_colors.dart';
import '../atoms/favorite_button_atom.dart';

class CarouselCardActionMolecule extends StatelessWidget {
  final VoidCallback onDetails;
  final bool isFavorited;
  final VoidCallback onFavoriteToggle;

  const CarouselCardActionMolecule({
    super.key,
    required this.onDetails,
    required this.isFavorited,
    required this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onDetails,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.charcoal,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'DETAILS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        FavoriteButtonAtom(
          isFavorited: isFavorited,
          onTap: onFavoriteToggle,
          size: 36,
        ),
      ],
    );
  }
}
