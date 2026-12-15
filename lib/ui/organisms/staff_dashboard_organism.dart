import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/table_order.dart';
import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';
import '../molecules/staff_dashboard_hero_molecule.dart';
import '../molecules/staff_dashboard_shortcut_molecule.dart';
import '../molecules/staff_order_summary_molecule.dart';

class StaffDashboardOrganism extends StatelessWidget {
  const StaffDashboardOrganism({
    super.key,
    required this.activeOrders,
    required this.pendingRequestCount,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onOpenKitchen,
    required this.onOpenRequests,
    required this.onOpenQrCodes,
  });

  final List<TableOrder> activeOrders;
  final int pendingRequestCount;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onOpenKitchen;
  final VoidCallback onOpenRequests;
  final VoidCallback onOpenQrCodes;

  @override
  Widget build(BuildContext context) {
    final counts = <OrderStatus, int>{};
    final tables = <String>{};
    for (final order in activeOrders) {
      counts.update(order.status, (count) => count + 1, ifAbsent: () => 1);
      tables.add(order.tableNumber);
    }
    final error = errorMessage;
    final waitingForOrders =
        activeOrders.isEmpty && (isLoading || error != null);
    final requests = StaffDashboardShortcutMolecule(
      icon: HugeIcons.strokeRoundedNotification01,
      title: 'Guest requests',
      detail: pendingRequestCount == 0 && (isLoading || error != null)
          ? 'Review requests from tables'
          : '$pendingRequestCount pending',
      onTap: onOpenRequests,
    );
    final qrCodes = StaffDashboardShortcutMolecule(
      icon: HugeIcons.strokeRoundedQrCode,
      title: 'QR tools',
      detail: 'Create and print table codes',
      onTap: onOpenQrCodes,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final gutter = constraints.maxWidth >= 700 ? 32.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: const Text(
                      'Staff dashboard',
                      style: TextStyle(
                        fontFamily: AppTypography.headingFamily,
                        fontSize: 34,
                        fontWeight: FontWeight.w600,
                        color: AppColors.menuInk,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (error != null) ...[
                    Card(
                      margin: EdgeInsets.zero,
                      color: AppColors.menuAccentLight,
                      elevation: 0,
                      child: ListTile(
                        title: const Text('Could not refresh the dashboard'),
                        subtitle: Text(error),
                        trailing: TextButton(
                          onPressed: onRetry,
                          child: const Text('Retry'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else if (isLoading) ...[
                    const LinearProgressIndicator(
                      color: AppColors.menuAccent,
                      backgroundColor: AppColors.menuBorder,
                      semanticsLabel: 'Loading dashboard',
                    ),
                    const SizedBox(height: 12),
                  ],
                  StaffDashboardHeroMolecule(
                    activeRoundCount: waitingForOrders
                        ? null
                        : activeOrders.length,
                    activeTableCount: waitingForOrders ? null : tables.length,
                    onOpenKitchen: onOpenKitchen,
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 360 ||
                          MediaQuery.textScalerOf(context).scale(15) > 20) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            requests,
                            const SizedBox(height: 12),
                            qrCodes,
                          ],
                        );
                      }

                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: requests),
                            const SizedBox(width: 14),
                            Expanded(child: qrCodes),
                          ],
                        ),
                      );
                    },
                  ),
                  if (!waitingForOrders) ...[
                    const SizedBox(height: 14),
                    StaffOrderSummaryMolecule(counts: counts),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
