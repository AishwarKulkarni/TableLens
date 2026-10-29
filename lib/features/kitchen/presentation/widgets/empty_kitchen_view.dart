import 'package:flutter/material.dart';
import '../../controllers/kitchen_dashboard_controller.dart';
import 'kitchen_theme.dart';

/// Screen view rendered when all orders have been completed and queue is empty.
class EmptyKitchenView extends StatelessWidget {
  final DateTime currentTime;
  final String formattedTime;
  final String formattedDate;
  final KitchenConnectionStatus connectionStatus;

  const EmptyKitchenView({
    super.key,
    required this.currentTime,
    required this.formattedTime,
    required this.formattedDate,
    required this.connectionStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Celebration Emoji
            const Text(
              '🎉',
              style: TextStyle(fontSize: 72),
            ),
            const SizedBox(height: 24),

            // Headline
            const Text(
              'ALL ORDERS SERVED!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: KitchenTheme.textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 32,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),

            // Subtitle
            const Text(
              'Kitchen is completely caught up.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: KitchenTheme.textMuted,
                fontSize: 18,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 36),

            // Live Digital Clock Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
              decoration: BoxDecoration(
                color: KitchenTheme.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: KitchenTheme.cardBorder, width: 2),
              ),
              child: Column(
                children: [
                  Text(
                    formattedTime,
                    style: const TextStyle(
                      color: KitchenTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 44,
                      letterSpacing: 2.0,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      color: KitchenTheme.textMuted,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Listening Connection Indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: KitchenTheme.normalGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: KitchenTheme.normalGreen.withValues(alpha: 0.4), width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: KitchenTheme.normalGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Connected & listening for orders',
                    style: TextStyle(
                      color: KitchenTheme.normalGreen,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
