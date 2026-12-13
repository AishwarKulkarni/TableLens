import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/menu_cubit.dart';
import '../../domain/entities/dish_modifier.dart';
import '../atoms/app_colors.dart';

class ModifierChipMolecule extends StatelessWidget {
  final ModifierOption option;
  final bool isSelected;
  final bool isMultiSelect;
  final VoidCallback? onTap;
  final String? currencyCode;
  final int? decimals;

  const ModifierChipMolecule({
    super.key,
    required this.option,
    required this.isSelected,
    this.isMultiSelect = false,
    this.onTap,
    this.currencyCode,
    this.decimals,
  });

  String _formatDelta(String currency, int fractionDigits) {
    final absVal = option.priceDelta.abs().toStringAsFixed(fractionDigits);
    if (option.priceDelta > 0) {
      return '+$currency $absVal';
    }
    return '-$currency $absVal';
  }

  @override
  Widget build(BuildContext context) {
    MenuState? menuState;
    try {
      menuState = context.watch<MenuCubit>().state;
    } catch (_) {}

    final activeCurrency =
        currencyCode ?? menuState?.restaurant?.currencyCode ?? '₹';
    final activeDecimals =
        decimals ?? menuState?.restaurant?.currencyDecimals ?? 0;

    final enabled = option.isAvailable && onTap != null;
    final hasDelta = option.priceDelta != 0;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;

    if (!option.isAvailable) {
      bgColor = AppColors.background;
      borderColor = AppColors.border;
      textColor = AppColors.textMuted;
    } else if (isSelected) {
      bgColor = AppColors.primaryLight;
      borderColor = AppColors.primary;
      textColor = AppColors.primaryDark;
    } else {
      bgColor = Colors.white;
      borderColor = AppColors.border;
      textColor = AppColors.textPrimary;
    }

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: isSelected && option.isAvailable ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isMultiSelect) ...[
              HugeIcon(
                icon: isSelected
                    ? HugeIcons.strokeRoundedCheckmarkSquare01
                    : HugeIcons.strokeRoundedSquare,
                size: 16,
                color: !option.isAvailable
                    ? AppColors.textMuted
                    : (isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary),
              ),
              const SizedBox(width: 6),
            ] else if (isSelected && option.isAvailable) ...[
              const HugeIcon(
                icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                option.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: textColor,
                  decoration: option.isAvailable
                      ? null
                      : TextDecoration.lineThrough,
                ),
              ),
            ),
            if (hasDelta) ...[
              const SizedBox(width: 6),
              Text(
                _formatDelta(activeCurrency, activeDecimals),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: !option.isAvailable
                      ? AppColors.textMuted
                      : (isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
