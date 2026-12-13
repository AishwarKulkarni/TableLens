import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../atoms/app_colors.dart';

class CarouselCardActionMolecule extends StatelessWidget {
  final VoidCallback onDetails;
  final VoidCallback onAdd;

  const CarouselCardActionMolecule({
    super.key,
    required this.onDetails,
    required this.onAdd,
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
              color: AppColors.menuInk,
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
        const Spacer(),
        IconButton.filled(
          tooltip: 'Add to cart',
          style: IconButton.styleFrom(
            backgroundColor: AppColors.menuAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: onAdd,
          icon: const HugeIcon(icon: HugeIcons.strokeRoundedAdd01),
        ),
      ],
    );
  }
}
