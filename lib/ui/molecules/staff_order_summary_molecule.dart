import 'package:flutter/material.dart';

import '../../domain/entities/table_order.dart';
import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';
import '../atoms/order_status_badge_atom.dart';

class StaffOrderSummaryMolecule extends StatelessWidget {
  const StaffOrderSummaryMolecule({super.key, required this.counts});

  final Map<OrderStatus, int> counts;

  @override
  Widget build(BuildContext context) {
    final statuses = [
      OrderStatus.dispatched,
      OrderStatus.inPreparation,
      OrderStatus.served,
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.menuSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.menuBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Order breakdown',
              style: TextStyle(
                fontFamily: AppTypography.headingFamily,
                fontSize: 21,
                fontWeight: FontWeight.w600,
                color: AppColors.menuInk,
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ColoredBox(
                color: AppColors.menuBorder,
                child: SizedBox(
                  height: 8,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final status in statuses)
                        if ((counts[status] ?? 0) > 0)
                          Expanded(
                            flex: counts[status]!,
                            child: ColoredBox(
                              color: OrderStatusBadgeAtom(status: status).color,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                for (final status in statuses)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OrderStatusBadgeAtom(status: status),
                      const SizedBox(width: 8),
                      Text(
                        '${counts[status] ?? 0}',
                        style: const TextStyle(
                          color: AppColors.menuInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
