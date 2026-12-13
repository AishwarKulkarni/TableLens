import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'app_colors.dart';

class ElapsedTimeAtom extends StatelessWidget {
  final DateTime timestamp;
  final DateTime? referenceTime;
  final TextStyle? style;
  final bool showIcon;

  const ElapsedTimeAtom({
    super.key,
    required this.timestamp,
    this.referenceTime,
    this.style,
    this.showIcon = true,
  });

  static String formatElapsed(DateTime timestamp, {DateTime? now}) {
    final effectiveNow = now ?? DateTime.now();
    final diff = effectiveNow.difference(timestamp);
    if (diff.isNegative || diff.inMinutes < 1) {
      return 'Just now';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes}m';
    }
    if (diff.inDays < 1) {
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
    }
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    return hours == 0 ? '${days}d' : '${days}d ${hours}h';
  }

  @override
  Widget build(BuildContext context) {
    final label = formatElapsed(timestamp, now: referenceTime);
    final effectiveStyle =
        style ??
        const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showIcon) ...[
          HugeIcon(
            icon: HugeIcons.strokeRoundedClock01,
            size: (effectiveStyle.fontSize ?? 12) + 1,
            color: effectiveStyle.color ?? AppColors.textSecondary,
          ),
          const SizedBox(width: 4),
        ],
        Text(label, style: effectiveStyle),
      ],
    );
  }
}
