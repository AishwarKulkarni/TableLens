import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/menu_cubit.dart';
import 'app_colors.dart';

class PriceTagAtom extends StatelessWidget {
  final double price;
  final String? currencyCode;
  final int? decimals;
  final TextStyle? style;

  const PriceTagAtom({
    super.key,
    required this.price,
    this.currencyCode,
    this.decimals,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    MenuState? menuState;
    try {
      menuState = context.watch<MenuCubit>().state;
    } catch (_) {}

    final activeCurrency =
        currencyCode ?? menuState?.restaurant?.currencyCode ?? 'KD';
    final activeDecimals =
        decimals ?? menuState?.restaurant?.currencyDecimals ?? 3;
    final formatted =
        '$activeCurrency ${price.toStringAsFixed(activeDecimals)}';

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
