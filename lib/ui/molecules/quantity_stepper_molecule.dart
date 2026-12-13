import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../atoms/app_colors.dart';

class QuantityStepperMolecule extends StatelessWidget {
  final int quantity;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  const QuantityStepperMolecule({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.menuCanvas,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: EdgeInsets.zero,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: HugeIcon(
              icon: quantity == 1
                  ? HugeIcons.strokeRoundedDelete02
                  : HugeIcons.strokeRoundedMinusSign,
              size: 12,
              color: AppColors.menuAccent,
            ),
            tooltip: quantity == 1 ? 'Remove item' : 'Decrease quantity',
            onPressed: onDecrement,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: EdgeInsets.zero,
            splashRadius: 16,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$quantity',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.menuInk,
              ),
            ),
          ),
          IconButton(
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedAdd01,
              size: 12,
              color: AppColors.menuAccent,
            ),
            tooltip: 'Increase quantity',
            onPressed: onIncrement,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: EdgeInsets.zero,
            splashRadius: 16,
          ),
        ],
      ),
    );
  }
}
