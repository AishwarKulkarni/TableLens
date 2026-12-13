import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/dish_thumbnail_atom.dart';
import '../atoms/price_tag_atom.dart';

class CartSuggestionMolecule extends StatelessWidget {
  final MenuItem item;
  final VoidCallback? onAdd;

  const CartSuggestionMolecule({super.key, required this.item, this.onAdd});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 136,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            alignment: AlignmentDirectional.bottomEnd,
            children: [
              SizedBox(
                height: 88,
                width: double.infinity,
                child: DishThumbnailAtom(imageUrl: item.imageUrl),
              ),
              Padding(
                padding: const EdgeInsets.all(2.0),
                child: IconButton(
                  tooltip: 'Add ${item.name}',
                  onPressed: onAdd,

                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.menuSurface,
                    foregroundColor: AppColors.menuAccent,
                  ),
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedAdd01,
                    size: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.menuInk,
              fontWeight: FontWeight.w600,
            ),
          ),
          PriceTagAtom(
            price: item.price,
            style: const TextStyle(color: AppColors.menuMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
