import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'app_colors.dart';

class CircleButtonAtom extends StatelessWidget {
  final List<List<dynamic>> icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color backgroundColor;
  final Color iconColor;
  final Color? borderColor;
  final String? tooltip;

  const CircleButtonAtom({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 32,
    this.iconSize = 18,
    this.backgroundColor = AppColors.primary,
    this.iconColor = Colors.white,
    this.borderColor,
    this.tooltip,
  });

  factory CircleButtonAtom.add({VoidCallback? onTap}) {
    return CircleButtonAtom(
      icon: HugeIcons.strokeRoundedAdd01,
      onTap: onTap,
      size: 32,
      iconSize: 20,
      backgroundColor: AppColors.primary,
      iconColor: Colors.white,
      tooltip: 'Add to cart',
    );
  }

  factory CircleButtonAtom.info({VoidCallback? onTap}) {
    return CircleButtonAtom(
      icon: HugeIcons.strokeRoundedInformationCircle,
      onTap: onTap,
      size: 26,
      iconSize: 16,
      backgroundColor: Colors.white.withValues(alpha: 0.9),
      iconColor: AppColors.primary,
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      tooltip: 'View details',
    );
  }

  factory CircleButtonAtom.header({
    required List<List<dynamic>> icon,
    VoidCallback? onTap,
    Color iconColor = Colors.white,
  }) {
    return CircleButtonAtom(
      icon: icon,
      onTap: onTap,
      size: 36,
      iconSize: 20,
      backgroundColor: Colors.black.withValues(alpha: 0.25),
      iconColor: iconColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget button = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: backgroundColor,
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1)
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: HugeIcon(icon: icon, size: iconSize, color: iconColor),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
