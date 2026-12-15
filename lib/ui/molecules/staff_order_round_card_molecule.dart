import 'package:flutter/material.dart';
import '../../domain/entities/table_order.dart';
import '../atoms/app_colors.dart';
import '../atoms/elapsed_time_atom.dart';
import '../atoms/order_status_badge_atom.dart';
import '../atoms/price_tag_atom.dart';

class StaffOrderRoundCardMolecule extends StatelessWidget {
  final TableOrder order;
  final bool isBusy;
  final VoidCallback? onAdvance;
  final DateTime? referenceTime;

  const StaffOrderRoundCardMolecule({
    super.key,
    required this.order,
    this.isBusy = false,
    this.onAdvance,
    this.referenceTime,
  });

  String? get _advanceButtonLabel {
    switch (order.status) {
      case OrderStatus.dispatched:
        return 'Start Preparing';
      case OrderStatus.inPreparation:
        return 'Mark Served';
      case OrderStatus.served:
        return 'Mark Settled';
      case OrderStatus.paid:
        return null;
    }
  }

  Color get _advanceButtonColor {
    switch (order.status) {
      case OrderStatus.dispatched:
        return AppColors.menuAccent;
      case OrderStatus.inPreparation:
        return AppColors.success;
      case OrderStatus.served:
        return AppColors.menuInk;
      case OrderStatus.paid:
        return AppColors.menuMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final buttonLabel = _advanceButtonLabel;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.menuCanvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.menuBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Round ${order.roundNumber}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.menuInk,
                ),
              ),
              const SizedBox(width: 8),
              OrderStatusBadgeAtom(status: order.status),
              const Spacer(),
              ElapsedTimeAtom(
                timestamp: order.timestamp,
                referenceTime: referenceTime,
              ),
            ],
          ),
          const Divider(height: 18, color: AppColors.menuBorder),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.quantity}x ${item.item.name}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.menuInk,
                          ),
                        ),
                        if (item.selectedModifiers.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.selectedModifiers
                                .map((m) => m.optionName)
                                .join(' • '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.menuMuted,
                            ),
                          ),
                        ],
                        if (item.specialInstructions != null &&
                            item.specialInstructions!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Note: "${item.specialInstructions!.trim()}"',
                            style: const TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: AppColors.menuAccent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PriceTagAtom(
                    price: item.totalPrice,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.menuInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 18, color: AppColors.menuBorder),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Round Total',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.menuMuted,
                ),
              ),
              PriceTagAtom(
                price: order.totalAmount,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.menuInk,
                ),
              ),
            ],
          ),
          if (buttonLabel != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: isBusy ? null : onAdvance,
              style: FilledButton.styleFrom(
                backgroundColor: _advanceButtonColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: isBusy
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
