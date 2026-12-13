import 'package:flutter/material.dart';

import '../../domain/entities/cart_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/dish_thumbnail_atom.dart';
import '../atoms/price_tag_atom.dart';
import 'quantity_stepper_molecule.dart';

class CartItemRowMolecule extends StatelessWidget {
  final CartItem item;
  final VoidCallback? onEdit;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  const CartItemRowMolecule({
    super.key,
    required this.item,
    this.onEdit,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 56,
            child: DishThumbnailAtom(imageUrl: item.item.imageUrl),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.item.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.menuInk,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.selectedModifiers.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.selectedModifiers.map((m) => m.optionName).join(' • '),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (item.specialInstructions != null &&
                    item.specialInstructions!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Note: "${item.specialInstructions}"',
                    style: const TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: AppColors.primaryDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                InkWell(
                  onTap: onEdit,

                  child: Text(
                    textAlign: TextAlign.left,
                    item.specialInstructions?.trim().isNotEmpty == true
                        ? 'Edit instructions'
                        : 'Add instructions',

                    style: TextStyle(color: AppColors.menuAccent, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PriceTagAtom(
                price: item.totalPrice,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.menuInk,
                ),
              ),
              const SizedBox(height: 6),
              QuantityStepperMolecule(
                quantity: item.quantity,
                onIncrement: onIncrement,
                onDecrement: onDecrement,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
