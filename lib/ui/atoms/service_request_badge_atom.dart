import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/service_request.dart';
import 'app_colors.dart';

class ServiceRequestBadgeAtom extends StatelessWidget {
  final ServiceRequestStatus status;
  final ServiceRequestType? type;
  final bool compact;

  const ServiceRequestBadgeAtom({
    super.key,
    required this.status,
    this.type,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final statusChip = _buildStatusBadge();
    if (type == null) {
      return statusChip;
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [_buildTypeBadge(type!), statusChip],
    );
  }

  Widget _buildTypeBadge(ServiceRequestType requestType) {
    final isBill = requestType == ServiceRequestType.requestCheck;
    final fg = isBill ? AppColors.menuAccent : AppColors.menuInk;
    final bg = isBill ? AppColors.menuAccentLight : AppColors.menuCanvas;
    final icon = isBill
        ? HugeIcons.strokeRoundedInvoice01
        : HugeIcons.strokeRoundedNotification03;
    final label = isBill ? 'Request Bill' : 'Call Waiter';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HugeIcon(icon: icon, size: compact ? 10 : 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge() {
    final (label, icon, color, bg) = switch (status) {
      ServiceRequestStatus.pending => (
        'Pending',
        HugeIcons.strokeRoundedClock01,
        AppColors.warning,
        AppColors.menuCanvas,
      ),
      ServiceRequestStatus.acknowledged => (
        'Acknowledged',
        HugeIcons.strokeRoundedView,
        AppColors.warning,
        AppColors.menuCanvas,
      ),
      ServiceRequestStatus.completed => (
        'Completed',
        HugeIcons.strokeRoundedCheckmarkCircle02,
        AppColors.success,
        AppColors.menuCanvas,
      ),
      ServiceRequestStatus.cancelled => (
        'Cancelled',
        HugeIcons.strokeRoundedCancelCircle,
        AppColors.menuMuted,
        AppColors.menuCanvas,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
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
