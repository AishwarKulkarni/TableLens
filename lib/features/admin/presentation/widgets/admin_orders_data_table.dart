import 'package:flutter/material.dart';
import '../../../../core/domain/models/order.dart';
import '../../../../core/utils/menu_pricing.dart';

/// Paginated and expandable order history table displaying frozen financial and dish snapshots.
class AdminOrdersDataTable extends StatefulWidget {
  final List<Order> orders;

  const AdminOrdersDataTable({
    super.key,
    required this.orders,
  });

  @override
  State<AdminOrdersDataTable> createState() => _AdminOrdersDataTableState();
}

class _AdminOrdersDataTableState extends State<AdminOrdersDataTable> {
  final Set<String> _expandedOrderIds = {};

  void _toggleExpansion(String orderId) {
    setState(() {
      if (_expandedOrderIds.contains(orderId)) {
        _expandedOrderIds.remove(orderId);
      } else {
        _expandedOrderIds.add(orderId);
      }
    });
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  static String _formatDisplayTimestamp(DateTime dt) {
    final month = _months[dt.month - 1];
    final day = dt.day;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    final second = dt.second.toString().padLeft(2, '0');
    return '$month $day, $hour:$minute:$second';
  }

  static String _formatShortOrderId(String id) {
    if (id.startsWith('#')) return id.toUpperCase();
    final cleaned = id.replaceFirst('ord-', '').replaceAll('-', '');
    if (cleaned.length <= 4) {
      return '#${cleaned.toUpperCase()}';
    }
    return '#${cleaned.substring(0, 4).toUpperCase()}';
  }

  static String _formatItemSummary(List<OrderItemSnapshot> items) {
    final totalCount = items.fold(0, (sum, i) => sum + i.quantity);
    return totalCount == 1 ? '1 item' : '$totalCount items';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Table Header
          Container(
            color: const Color(0xFFF1F5F9),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const SizedBox(width: 40), // Expand chevron spacer
                _buildHeaderCell('Order ID', width: 90),
                _buildHeaderCell('Table', width: 70),
                _buildHeaderCell('Submitted', width: 150),
                _buildHeaderCell('Line Items Summary', flex: 2),
                _buildHeaderCell('Total', width: 110, align: TextAlign.right),
                _buildHeaderCell('Status', width: 100, align: TextAlign.center),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),

          // Order Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.orders.length,
            separatorBuilder: (_, __) => const Divider(height: 1, thickness: 1),
            itemBuilder: (context, index) {
              final order = widget.orders[index];
              final isExpanded = _expandedOrderIds.contains(order.id);

              return Column(
                key: Key('order_row_${order.id}'),
                children: [
                  InkWell(
                    onTap: () => _toggleExpansion(order.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 40,
                            child: IconButton(
                              key: Key('expand_btn_${order.id}'),
                              icon: Icon(
                                isExpanded ? Icons.expand_more : Icons.chevron_right,
                                color: Colors.grey.shade700,
                                size: 20,
                              ),
                              onPressed: () => _toggleExpansion(order.id),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ),
                          SizedBox(
                            width: 90,
                            child: Text(
                              _formatShortOrderId(order.id),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 70,
                            child: Text(
                              'T-${order.tableNumber}',
                              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                            ),
                          ),
                          SizedBox(
                            width: 150,
                            child: Text(
                              _formatDisplayTimestamp(order.submittedAt),
                              style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              _formatItemSummary(order.items),
                              style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
                            ),
                          ),
                          SizedBox(
                            width: 110,
                            child: Text(
                              MenuPricing.formatCurrency(order.totalPaise),
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                          SizedBox(
                            width: 100,
                            child: Center(child: _buildStatusBadge(order.status, order.id)),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Expandable Snapshot Drill-down
                  if (isExpanded)
                    _buildExpandedOrderDetails(order),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(
    String label, {
    double? width,
    int? flex,
    TextAlign align = TextAlign.left,
  }) {
    final text = Text(
      label,
      textAlign: align,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Color(0xFF475569),
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: text);
    }
    return Expanded(flex: flex ?? 1, child: text);
  }

  Widget _buildStatusBadge(OrderStatus status, String orderId) {
    final isDone = status == OrderStatus.done;
    final bgColor = isDone ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
    final textColor = isDone ? const Color(0xFF166534) : const Color(0xFF92400E);
    final borderColor = isDone ? const Color(0xFF86EFAC) : const Color(0xFFFCD34D);

    return Container(
      key: Key('status_badge_$orderId'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildExpandedOrderDetails(Order order) {
    return Container(
      key: Key('order_details_${order.id}'),
      width: double.infinity,
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Frozen Line Items Snapshot',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '(${order.id})',
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...order.items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isLast = index == order.items.length - 1;
            final treePrefix = isLast ? '└── ' : '├── ';
            final subtotal = item.dishPriceSnapshot * item.quantity;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    treePrefix,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      color: Colors.grey.shade500,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    '${item.quantity}x ${item.dishNameSnapshot}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '@ ${MenuPricing.formatCurrency(item.dishPriceSnapshot)} ea  = ${MenuPricing.formatCurrency(subtotal)}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  if (item.specialRequest != null && item.specialRequest!.trim().isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '(Note: "${item.specialRequest}")',
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.orange.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
