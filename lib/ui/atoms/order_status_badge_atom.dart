import 'package:flutter/material.dart';
import '../../domain/entities/table_order.dart';
import 'app_colors.dart';

class OrderStatusBadgeAtom extends StatelessWidget {
  final OrderStatus status;
  final bool compact;

  const OrderStatusBadgeAtom({
    super.key,
    required this.status,
    this.compact = false,
  });

  String get label {
    switch (status) {
      case OrderStatus.dispatched:
        return 'Dispatched';
      case OrderStatus.inPreparation:
        return 'In Preparation';
      case OrderStatus.served:
        return 'Served';
    }
  }

  IconData get icon {
    switch (status) {
      case OrderStatus.dispatched:
        return Icons.send_rounded;
      case OrderStatus.inPreparation:
        return Icons.kitchen;
      case OrderStatus.served:
        return Icons.check_circle_rounded;
    }
  }

  Color get color {
    switch (status) {
      case OrderStatus.dispatched:
        return const Color(0xFF1976D2);
      case OrderStatus.inPreparation:
        return AppColors.warning;
      case OrderStatus.served:
        return AppColors.success;
    }
  }

  Color get backgroundColor {
    switch (status) {
      case OrderStatus.dispatched:
        return const Color(0xFFE3F2FD);
      case OrderStatus.inPreparation:
        return const Color(0xFFFFF3E0);
      case OrderStatus.served:
        return const Color(0xFFE8F5E9);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 10 : 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
