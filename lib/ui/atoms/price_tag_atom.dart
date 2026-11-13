import 'package:flutter/material.dart';
import 'app_colors.dart';

class PriceTagAtom extends StatelessWidget {
  final double price;
  final String currencyCode;
  final int decimals;
  final TextStyle? style;

  const PriceTagAtom({
    super.key,
    required this.price,
    this.currencyCode = 'KD',
    this.decimals = 3,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = '$currencyCode ${price.toStringAsFixed(decimals)}';
    return Text(
      formatted,
      style: style ??
          const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
    );
  }
}

