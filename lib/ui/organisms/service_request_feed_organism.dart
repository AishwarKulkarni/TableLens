import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/service_request.dart';
import '../atoms/app_colors.dart';
import '../molecules/service_request_tile_molecule.dart';

class ServiceRequestFeedOrganism extends StatelessWidget {
  final List<ServiceRequest> requests;
  final Set<String> tablesReadyToSettle;
  final Set<String> busyRequestIds;
  final Set<String> busySettlementTables;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<String> onAcknowledge;
  final ValueChanged<String> onComplete;
  final void Function(String tableNumber, String? billRequestId) onSettleTable;
  final VoidCallback? onRetry;
  final VoidCallback? onDismissError;

  const ServiceRequestFeedOrganism({
    super.key,
    required this.requests,
    required this.tablesReadyToSettle,
    this.busyRequestIds = const {},
    this.busySettlementTables = const {},
    this.isLoading = false,
    this.errorMessage,
    required this.onAcknowledge,
    required this.onComplete,
    required this.onSettleTable,
    this.onRetry,
    this.onDismissError,
  });

  @override
  Widget build(BuildContext context) {
    final orderedRequests = List<ServiceRequest>.from(requests)
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (errorMessage != null && errorMessage!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEF9A9A)),
              ),
              child: Row(
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedAlertCircle,
                    color: Color(0xFFC62828),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFC62828),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (onRetry != null)
                    TextButton(onPressed: onRetry, child: const Text('Retry')),
                  if (onDismissError != null)
                    IconButton(
                      onPressed: onDismissError,
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedCancel01,
                        size: 18,
                      ),
                      color: const Color(0xFFC62828),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          ),
        Expanded(child: _buildBody(orderedRequests)),
      ],
    );
  }

  Widget _buildBody(List<ServiceRequest> orderedRequests) {
    if (isLoading && orderedRequests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.menuAccent),
        ),
      );
    }

    if (orderedRequests.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HugeIcon(
                icon: HugeIcons.strokeRoundedNotification01,
                size: 48,
                color: AppColors.menuMuted,
              ),
              SizedBox(height: 12),
              Text(
                'No active service requests',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.menuInk,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4),
              Text(
                'Waiter calls and bill requests from guests will appear here.',
                style: TextStyle(fontSize: 13, color: AppColors.menuMuted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: orderedRequests.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final req = orderedRequests[index];
            final isBill = req.type == ServiceRequestType.requestCheck;
            return ServiceRequestTileMolecule(
              key: ValueKey(req.id),
              request: req,
              canSettle: tablesReadyToSettle.contains(req.tableNumber),
              isBusy: busyRequestIds.contains(req.id),
              isSettling: busySettlementTables.contains(req.tableNumber),
              onAcknowledge: () => onAcknowledge(req.id),
              onComplete: () => onComplete(req.id),
              onSettleTable: isBill
                  ? () => onSettleTable(req.tableNumber, req.id)
                  : null,
            );
          },
        ),
      ),
    );
  }
}
