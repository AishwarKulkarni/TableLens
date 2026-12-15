import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/table_order.dart';
import '../atoms/app_colors.dart';
import '../atoms/order_status_badge_atom.dart';
import '../atoms/price_tag_atom.dart';

class OrderSummaryModalOrganism extends StatelessWidget {
  final TableOrder latestOrder;
  final List<TableOrder> orderHistory;
  final VoidCallback onOrderMore;
  final VoidCallback? onRequestBill;
  final VoidCallback? onRetrySync;

  const OrderSummaryModalOrganism({
    super.key,
    required this.latestOrder,
    required this.orderHistory,
    required this.onOrderMore,
    this.onRequestBill,
    this.onRetrySync,
  });

  List<List<dynamic>> _headerIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.dispatched:
        return HugeIcons.strokeRoundedSent;
      case OrderStatus.inPreparation:
        return HugeIcons.strokeRoundedChefHat;
      case OrderStatus.served:
        return HugeIcons.strokeRoundedCheckmarkCircle02;
      case OrderStatus.paid:
        return HugeIcons.strokeRoundedInvoice01;
    }
  }

  Color _headerIconColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.dispatched:
        return const Color(0xFF1976D2);
      case OrderStatus.inPreparation:
        return AppColors.warning;
      case OrderStatus.served:
        return AppColors.success;
      case OrderStatus.paid:
        return AppColors.textSecondary;
    }
  }

  Color _headerBgColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.dispatched:
        return const Color(0xFFE3F2FD);
      case OrderStatus.inPreparation:
        return const Color(0xFFFFF3E0);
      case OrderStatus.served:
        return const Color(0xFFE8F5E9);
      case OrderStatus.paid:
        return const Color(0xFFF3F4F6);
    }
  }

  String _headerTitle(OrderStatus status) {
    switch (status) {
      case OrderStatus.dispatched:
        return 'Order Dispatched!';
      case OrderStatus.inPreparation:
        return 'In Preparation';
      case OrderStatus.served:
        return 'Order Served!';
      case OrderStatus.paid:
        return 'Order Settled';
    }
  }

  String _headerDescription(OrderStatus status, String tableNumber) {
    switch (status) {
      case OrderStatus.dispatched:
        return 'Your order for Table $tableNumber has been received by the kitchen.';
      case OrderStatus.inPreparation:
        return 'The kitchen is preparing your order for Table $tableNumber.';
      case OrderStatus.served:
        return 'Your order for Table $tableNumber has been served. Enjoy your meal!';
      case OrderStatus.paid:
        return 'Your order for Table $tableNumber has been settled. Thank you for dining with us!';
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = latestOrder.status;

    return Container(
      constraints: const BoxConstraints(maxHeight: 650),
      decoration: const BoxDecoration(
        color: AppColors.menuSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onRetrySync != null)
              MaterialBanner(
                content: const Text('Orders may be out of date.'),
                actions: [
                  TextButton(
                    onPressed: onRetrySync,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: _headerBgColor(status),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 7, 8),
                  child: HugeIcon(
                    icon: _headerIcon(status),
                    color: _headerIconColor(status),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _headerTitle(status),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              _headerDescription(status, latestOrder.tableNumber),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Round ${latestOrder.roundNumber} Items',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      OrderStatusBadgeAtom(status: latestOrder.status),
                    ],
                  ),
                  const Divider(height: 20, color: AppColors.border),
                  ...latestOrder.items.map(
                    (ci) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${ci.quantity}x ${ci.item.name}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (ci.selectedModifiers.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    ci.selectedModifiers
                                        .map((m) => m.optionName)
                                        .join(' • '),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                                if (ci.specialInstructions != null &&
                                    ci.specialInstructions!
                                        .trim()
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Note: "${ci.specialInstructions}"',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          PriceTagAtom(price: ci.totalPrice),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 20, color: AppColors.border),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Round Total',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      PriceTagAtom(
                        price: latestOrder.totalAmount,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (orderHistory.length > 1) ...[
              const SizedBox(height: 16),
              const Text(
                'Previous Rounds This Visit',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...orderHistory
                  .where((o) => o.id != latestOrder.id)
                  .map(
                    (pastOrder) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Round ${pastOrder.roundNumber} (${pastOrder.items.length} items)',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                OrderStatusBadgeAtom(
                                  status: pastOrder.status,
                                  compact: true,
                                ),
                              ],
                            ),
                          ),
                          PriceTagAtom(price: pastOrder.totalAmount),
                        ],
                      ),
                    ),
                  ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onOrderMore,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.menuAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Order More Items',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            if (onRequestBill != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRequestBill,
                icon: const HugeIcon(
                  icon: HugeIcons.strokeRoundedInvoice01,
                  size: 20,
                ),
                label: const Text(
                  'Request Bill / Check',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
