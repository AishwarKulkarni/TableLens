import 'package:flutter/material.dart';
import '../../../../core/domain/models/order.dart';
import '../../controllers/kitchen_dashboard_controller.dart';
import 'kitchen_theme.dart';
import 'wait_timer_badge.dart';
import 'special_request_callout.dart';

/// Self-contained ticket card surface rendering table number, line items,
/// interactive prep checklist, special requests, and bump button with 200ms exit animation.
class OrderCard extends StatefulWidget {
  final Order order;
  final int position;
  final Duration elapsedDuration;
  final OrderUrgency urgency;
  final String formattedWaitTime;
  final bool Function(String itemId) isItemPlated;
  final void Function(String itemId) onToggleItemPlated;
  final VoidCallback onMarkDone;

  const OrderCard({
    super.key,
    required this.order,
    required this.position,
    required this.elapsedDuration,
    required this.urgency,
    required this.formattedWaitTime,
    required this.isItemPlated,
    required this.onToggleItemPlated,
    required this.onMarkDone,
  });

  @override
  State<OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<OrderCard> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.08, -0.04),
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    ));

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onMarkDone();
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _handleMarkDone() {
    if (_isExiting) return;
    setState(() => _isExiting = true);
    _animController.forward();
  }

  Color get _borderColor {
    switch (widget.urgency) {
      case OrderUrgency.normal:
        return KitchenTheme.normalGreen;
      case OrderUrgency.warning:
        return KitchenTheme.warningAmber;
      case OrderUrgency.critical:
        return KitchenTheme.criticalRed;
    }
  }

  Color get _surfaceColor {
    if (widget.urgency == OrderUrgency.critical) {
      return KitchenTheme.criticalTint;
    }
    return KitchenTheme.cardSurface;
  }

  String _formatSubmitTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String get _shortId {
    if (widget.order.id.length > 6) {
      return '#${widget.order.id.substring(0, 6)}';
    }
    return '#${widget.order.id}';
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 1.0, end: 0.0).animate(_fadeAnimation),
      child: SlideTransition(
        position: _slideAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: _borderColor.withValues(alpha: 0.12),
                blurRadius: 10,
                spreadRadius: 1,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Table badge, wait timer & short hash
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Table Badge
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: _borderColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _borderColor, width: 1.5),
                            ),
                            child: Text(
                              'TABLE ${widget.order.tableNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: KitchenTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Live Wait Timer Badge
                        WaitTimerBadge(
                          formattedTime: widget.formattedWaitTime,
                          urgency: widget.urgency,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$_shortId · ${widget.order.items.length} ${widget.order.items.length == 1 ? 'item' : 'items'}',
                          style: const TextStyle(
                            color: KitchenTheme.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _formatSubmitTime(widget.order.submittedAt),
                          style: const TextStyle(
                            color: KitchenTheme.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(color: KitchenTheme.cardBorder, height: 1),

              // Line Items list with interactive strikethrough checklist
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final item in widget.order.items) ...[
                      _buildLineItemRow(item),
                      if (item.specialRequest != null && item.specialRequest!.trim().isNotEmpty)
                        SpecialRequestCallout(request: item.specialRequest!.trim()),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),

              const Spacer(),
              const Divider(color: KitchenTheme.cardBorder, height: 1),

              // Bump Button: MARK DONE ✓ (min height 56px)
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isExiting ? null : _handleMarkDone,
                    icon: const Icon(Icons.check_circle_outline, size: 22),
                    label: const Text(
                      'MARK DONE  ✓',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: KitchenTheme.normalGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLineItemRow(OrderItemSnapshot item) {
    final plated = widget.isItemPlated(item.id);

    return InkWell(
      onTap: () => widget.onToggleItemPlated(item.id),
      borderRadius: BorderRadius.circular(8),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: plated ? 0.45 : 1.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Quantity pill: [ 2x ]
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: KitchenTheme.pillBackground,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${item.quantity}x',
                  style: const TextStyle(
                    color: KitchenTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Dish name snapshot
              Expanded(
                child: Text(
                  item.dishNameSnapshot,
                  style: TextStyle(
                    color: KitchenTheme.textSecondary,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    decoration: plated ? TextDecoration.lineThrough : null,
                    decorationThickness: 2,
                  ),
                ),
              ),
              if (plated) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.check_circle,
                  color: KitchenTheme.normalGreen,
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
