import 'package:flutter/material.dart';
import '../../controllers/admin_orders_controller.dart';

/// Pagination controls displaying current page indicator and Previous/Next buttons.
class AdminOrdersPaginationBar extends StatelessWidget {
  final AdminOrdersController controller;

  const AdminOrdersPaginationBar({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final startItem = controller.totalOrdersCount == 0
        ? 0
        : (controller.currentPage - 1) * controller.pageSize + 1;
    final endItem = ((controller.currentPage - 1) * controller.pageSize + controller.orders.length)
        .clamp(0, controller.totalOrdersCount);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          // Order range summary
          Text(
            controller.totalOrdersCount == 0
                ? '0 orders'
                : 'Showing $startItem–$endItem of ${controller.totalOrdersCount} orders',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),

          // Pagination buttons & indicator
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                key: const Key('pagination_prev_btn'),
                onPressed: controller.canGoPrevious ? () => controller.previousPage() : null,
                icon: const Icon(Icons.chevron_left, size: 18),
                label: const Text('Previous'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Page ${controller.currentPage} of ${controller.totalPages}',
                  key: const Key('pagination_page_indicator'),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('pagination_next_btn'),
                onPressed: controller.canGoNext ? () => controller.nextPage() : null,
                icon: const Icon(Icons.chevron_right, size: 18),
                label: const Text('Next'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
