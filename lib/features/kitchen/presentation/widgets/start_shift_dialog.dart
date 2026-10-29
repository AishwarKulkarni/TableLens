import 'package:flutter/material.dart';
import 'kitchen_theme.dart';

/// Modal dialog presented on initial dashboard boot to unlock browser Web Audio autoplay
/// policies and request Screen Wake Lock.
class StartShiftDialog extends StatelessWidget {
  final VoidCallback onStartShift;

  const StartShiftDialog({
    super.key,
    required this.onStartShift,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: KitchenTheme.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: KitchenTheme.cardBorder, width: 2),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: KitchenTheme.normalGreen.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: KitchenTheme.normalGreen, width: 2),
              ),
              child: const Text('👨‍🍳', style: TextStyle(fontSize: 40)),
            ),
            const SizedBox(height: 20),
            const Text(
              'TABLELENS KITCHEN',
              style: TextStyle(
                color: KitchenTheme.normalGreen,
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Ready for service?',
              style: TextStyle(
                color: KitchenTheme.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 26,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tap below to enable live sound alerts and lock screen display on.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: KitchenTheme.textMuted,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: onStartShift,
                icon: const Text('🔊', style: TextStyle(fontSize: 20)),
                label: const Text(
                  'START SHIFT',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: KitchenTheme.normalGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
