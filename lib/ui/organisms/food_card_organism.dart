import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/circle_button_atom.dart';
import '../atoms/price_tag_atom.dart';

class FoodCardOrganism extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onAdd;
  final VoidCallback onInfo;

  const FoodCardOrganism({
    super.key,
    required this.item,
    required this.onAdd,
    required this.onInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.menuSurface,
        border: Border.all(color: AppColors.menuBorder),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.network(
                      item.imageUrl,
                      width: 104,
                      height: 104,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.primaryLight,
                        child: const HugeIcon(
                          icon: HugeIcons.strokeRoundedRestaurant01,
                          color: AppColors.primary,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -2,
                  left: -6,
                  child: CircleButtonAtom.info(onTap: onInfo),
                ),
                Positioned(
                  bottom: -2,
                  right: -6,
                  child: CircleButtonAtom.add(onTap: onAdd),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              item.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.menuInk,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            PriceTagAtom(
              price: item.price,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.menuAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
