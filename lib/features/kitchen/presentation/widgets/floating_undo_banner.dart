import 'package:flutter/material.dart';
import '../../../../core/domain/models/order.dart';
import 'kitchen_theme.dart';

/// Floating bottom banner appearing for 5 seconds when an order is bumped,
/// allowing kitchen line cooks to immediately undo and restore the ticket.
class FloatingUndoBanner extends StatelessWidget {
  final Order order;
  final int countdownSeconds;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  const FloatingUndoBanner({
    super.key,
    required this.order,
    required this.countdownSeconds,
    required this.onUndo,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 520),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: KitchenTheme.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KitchenTheme.normalGreen, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 16,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: KitchenTheme.normalGreen,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Table ${order.tableNumber} marked done.',
                    style: const TextStyle(
                      color: KitchenTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // UNDO (5s) Button
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    key: const Key('undo-bump-button'),
                    onPressed: onUndo,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: KitchenTheme.warningAmber,
                      foregroundColor: Colors.black,
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'UNDO (${countdownSeconds}s)',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  key: const Key('dismiss-undo-button'),
                  tooltip: 'Dismiss',
                  onPressed: onDismiss,
                  icon: const Icon(
                    Icons.close,
                    color: KitchenTheme.textMuted,
                    size: 20,
                  ),
                  splashRadius: 20,
                ),
              ],
            ),
          ),
          // Shrinking linear progress indicator
          LinearProgressIndicator(
            value: (countdownSeconds.clamp(0, 5)) / 5.0,
            minHeight: 4,
            backgroundColor: KitchenTheme.cardBorder,
            valueColor: const AlwaysStoppedAnimation<Color>(KitchenTheme.normalGreen),
          ),
        ],
      ),
    );
  }
}
