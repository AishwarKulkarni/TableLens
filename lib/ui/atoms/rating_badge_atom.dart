import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'app_colors.dart';

class RatingBadgeAtom extends StatelessWidget {
  final double rating;
  final bool showReviewsLabel;

  const RatingBadgeAtom({
    super.key,
    required this.rating,
    this.showReviewsLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final fullStars = rating.floor();
    final hasHalf = (rating - fullStars) >= 0.5;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.ratingAmber,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...List.generate(5, (i) {
            if (i < fullStars) {
              return const HugeIcon(
                icon: HugeIcons.strokeRoundedStar,
                color: Colors.white,
                size: 14,
              );
            } else if (i == fullStars && hasHalf) {
              return const HugeIcon(
                icon: HugeIcons.strokeRoundedStarHalf,
                color: Colors.white,
                size: 14,
              );
            }
            return const HugeIcon(
              icon: HugeIcons.strokeRoundedStar,
              color: Colors.white38,
              size: 14,
            );
          }),
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (showReviewsLabel) ...[
            const SizedBox(width: 8),
            const Text(
              'SEE REVIEWS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
