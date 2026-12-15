import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/service_request.dart';
import '../atoms/app_colors.dart';
import '../atoms/elapsed_time_atom.dart';
import '../atoms/service_request_badge_atom.dart';

enum _TileAction { acknowledge, complete }

class ServiceRequestTileMolecule extends StatefulWidget {
  final ServiceRequest request;
  final bool isBusy;
  final bool isSettling;
  final bool canSettle;
  final VoidCallback? onAcknowledge;
  final VoidCallback? onComplete;
  final VoidCallback? onSettleTable;
  final DateTime? referenceTime;

  const ServiceRequestTileMolecule({
    super.key,
    required this.request,
    this.isBusy = false,
    this.isSettling = false,
    required this.canSettle,
    this.onAcknowledge,
    this.onComplete,
    this.onSettleTable,
    this.referenceTime,
  });

  @override
  State<ServiceRequestTileMolecule> createState() =>
      _ServiceRequestTileMoleculeState();
}

class _ServiceRequestTileMoleculeState
    extends State<ServiceRequestTileMolecule> {
  _TileAction? _pendingAction;

  bool get _isBillRequest =>
      widget.request.type == ServiceRequestType.requestCheck;
  bool get _isAnyBusy => widget.isBusy || widget.isSettling;

  @override
  void didUpdateWidget(covariant ServiceRequestTileMolecule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isBusy && _pendingAction != null) {
      _pendingAction = null;
    }
  }

  void _handleAcknowledge() {
    setState(() => _pendingAction = _TileAction.acknowledge);
    widget.onAcknowledge?.call();
  }

  void _handleComplete() {
    setState(() => _pendingAction = _TileAction.complete);
    widget.onComplete?.call();
  }

  bool _isActionBusy(_TileAction action) {
    if (!widget.isBusy) return false;
    return _pendingAction == null || _pendingAction == action;
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final reason = request.reason?.trim();
    final hasReason = reason != null && reason.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.menuSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _isBillRequest
              ? AppColors.menuAccent.withValues(alpha: 0.45)
              : AppColors.menuBorder,
          width: _isBillRequest ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.menuInk.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedTableRound,
                    size: 14,
                    color: _isBillRequest
                        ? AppColors.menuAccent
                        : AppColors.menuInk,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Table ${request.tableNumber}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _isBillRequest
                          ? AppColors.menuAccent
                          : AppColors.menuInk,
                    ),
                  ),
                  Spacer(),
                  ElapsedTimeAtom(
                    timestamp: request.requestedAt,
                    referenceTime: widget.referenceTime,
                  ),
                ],
              ),
              const Divider(height: 1, color: AppColors.menuBorder),
              ServiceRequestBadgeAtom(
                status: request.status,
                type: request.type,
              ),
            ],
          ),
          if (!_isBillRequest && hasReason) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.menuCanvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.menuBorder),
              ),
              child: Row(
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedMessage01,
                    size: 15,
                    color: AppColors.menuMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      reason,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.menuInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_isBillRequest) ...[
            const SizedBox(height: 8),
            Text(
              'Guest requested the bill for Table ${request.tableNumber}.',
              style: const TextStyle(fontSize: 13, color: AppColors.menuMuted),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.start,
            children: [
              if (request.status == ServiceRequestStatus.pending)
                OutlinedButton(
                  onPressed: _isAnyBusy || widget.onAcknowledge == null
                      ? null
                      : _handleAcknowledge,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.menuInk,
                    side: const BorderSide(color: AppColors.menuBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  child: _isActionBusy(_TileAction.acknowledge)
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Acknowledge',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              if (request.status == ServiceRequestStatus.pending ||
                  request.status == ServiceRequestStatus.acknowledged)
                OutlinedButton(
                  onPressed: _isAnyBusy || widget.onComplete == null
                      ? null
                      : _handleComplete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.menuInk,
                    side: const BorderSide(color: AppColors.menuBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  child: _isActionBusy(_TileAction.complete)
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Complete',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              if (_isBillRequest && widget.onSettleTable != null)
                FilledButton.icon(
                  onPressed: _isAnyBusy || !widget.canSettle
                      ? null
                      : widget.onSettleTable,
                  icon: widget.isSettling
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const HugeIcon(
                          icon: HugeIcons.strokeRoundedPayment01,
                          size: 16,
                        ),
                  label: const Text(
                    'Settle Table',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.menuAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
