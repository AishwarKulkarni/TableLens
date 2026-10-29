import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/domain/models/order.dart';
import 'kitchen_theme.dart';
import 'special_request_callout.dart';

/// 440px wide slide-over History Drawer displaying completed orders for today
/// and providing a "Recall to Active" operational control.
class HistoryDrawer extends StatelessWidget {
  final List<Order> completedOrders;
  final int completedCount;
  final String Function(DateTime completedAt) formatCompletedTime;
  final void Function(String orderId) onRecallOrder;
  final VoidCallback onClose;

  const HistoryDrawer({
    super.key,
    required this.completedOrders,
    required this.completedCount,
    required this.formatCompletedTime,
    required this.onRecallOrder,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth = math.min(440.0, screenWidth);

    return SizedBox(
      width: drawerWidth,
      child: Drawer(
        backgroundColor: KitchenTheme.background,
        elevation: 16,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(left: Radius.circular(16)),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drawer Header
              _buildHeader(context),
              const Divider(color: KitchenTheme.cardBorder, height: 1),

              // Drawer Body: List of completed orders or empty state
              Expanded(
                child: completedOrders.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: completedOrders.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = completedOrders[index];
                          return _buildCompletedOrderCard(order);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'COMPLETED ORDERS (TODAY)',
                  style: TextStyle(
                    color: KitchenTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              IconButton(
                key: const Key('close-history-drawer-button'),
                tooltip: 'Close History',
                onPressed: onClose,
                icon: const Icon(Icons.close, color: KitchenTheme.textPrimary, size: 24),
                splashRadius: 24,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$completedCount ${completedCount == 1 ? 'order' : 'orders'} completed today',
            style: const TextStyle(
              color: KitchenTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history,
              size: 48,
              color: KitchenTheme.textMuted,
            ),
            SizedBox(height: 12),
            Text(
              'No completed orders yet today.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: KitchenTheme.textMuted,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedOrderCard(Order order) {
    final completionTimestamp = order.completedAt ?? order.submittedAt;
    final formattedTime = formatCompletedTime(completionTimestamp);

    return Container(
      decoration: BoxDecoration(
        color: KitchenTheme.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KitchenTheme.cardBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Table badge and completed timestamp
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: KitchenTheme.pillBackground,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: KitchenTheme.cardBorder),
                ),
                child: Text(
                  'Table ${order.tableNumber}',
                  style: const TextStyle(
                    color: KitchenTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                formattedTime,
                style: const TextStyle(
                  color: KitchenTheme.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: KitchenTheme.cardBorder, height: 1),
          const SizedBox(height: 10),

          // Itemized dishes & quantities
          for (final item in order.items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: KitchenTheme.pillBackground,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${item.quantity}x',
                      style: const TextStyle(
                        color: KitchenTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.dishNameSnapshot,
                      style: const TextStyle(
                        color: KitchenTheme.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (item.specialRequest != null && item.specialRequest!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              SpecialRequestCallout(request: item.specialRequest!.trim()),
            ],
          ],

          const SizedBox(height: 14),

          // [ ↩️ RECALL TO ACTIVE ] Button
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              key: Key('recall-order-${order.id}'),
              onPressed: () => onRecallOrder(order.id),
              icon: const Text('↩️', style: TextStyle(fontSize: 16)),
              label: const Text(
                'RECALL TO ACTIVE',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: KitchenTheme.warningAmber,
                side: const BorderSide(color: KitchenTheme.warningAmber, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                backgroundColor: KitchenTheme.warningAmber.withValues(alpha: 0.1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
