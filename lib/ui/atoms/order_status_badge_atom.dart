import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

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
      case OrderStatus.paid:
        return 'Settled';
    }
  }

  List<List<dynamic>> get icon {
    switch (status) {
      case OrderStatus.dispatched:
        return HugeIcons.strokeRoundedSent;
      case OrderStatus.inPreparation:
        return HugeIcons.strokeRoundedChefHat;
      case OrderStatus.served:
        return HugeIcons.strokeRoundedCheckmarkCircle02;
      case OrderStatus.paid:
        return HugeIcons.strokeRoundedInvoice01;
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
      case OrderStatus.paid:
        return AppColors.textSecondary;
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
      case OrderStatus.paid:
        return const Color(0xFFF3F4F6);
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
          HugeIcon(icon: icon, size: compact ? 10 : 12, color: color),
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
