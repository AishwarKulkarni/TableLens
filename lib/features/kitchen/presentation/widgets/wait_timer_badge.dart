import 'package:flutter/material.dart';
import '../../controllers/kitchen_dashboard_controller.dart';
import 'kitchen_theme.dart';

/// Dynamic color-shifting elapsed wait timer badge (<10m green, 10–20m amber, >=20m red).
class WaitTimerBadge extends StatefulWidget {
  final String formattedTime;
  final OrderUrgency urgency;

  const WaitTimerBadge({
    super.key,
    required this.formattedTime,
    required this.urgency,
  });

  @override
  State<WaitTimerBadge> createState() => _WaitTimerBadgeState();
}

class _WaitTimerBadgeState extends State<WaitTimerBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.urgency == OrderUrgency.critical) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant WaitTimerBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.urgency == OrderUrgency.critical && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (widget.urgency != OrderUrgency.critical && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color get _color {
    switch (widget.urgency) {
      case OrderUrgency.normal:
        return KitchenTheme.normalGreen;
      case OrderUrgency.warning:
        return KitchenTheme.warningAmber;
      case OrderUrgency.critical:
        return KitchenTheme.criticalRed;
    }
  }

  String get _stageLabel {
    switch (widget.urgency) {
      case OrderUrgency.normal:
        return 'Normal';
      case OrderUrgency.warning:
        return 'Warning';
      case OrderUrgency.critical:
        return 'CRITICAL';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;

    Widget badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('⏱️ ', style: TextStyle(fontSize: 13)),
          Text(
            widget.formattedTime,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '($_stageLabel)',
            style: TextStyle(
              color: color.withValues(alpha: 0.9),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (widget.urgency == OrderUrgency.critical) {
      return AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _pulseAnimation.value,
            child: child,
          );
        },
        child: badge,
      );
    }

    return badge;
  }
}
