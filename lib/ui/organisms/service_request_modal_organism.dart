import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/service_request.dart';
import '../atoms/app_colors.dart';

class ServiceRequestModalOrganism extends StatefulWidget {
  final String tableNumber;
  final ValueChanged<String?> onCallWaiter;
  final VoidCallback onRequestBill;
  final Future<bool> Function(String?)? onCallWaiterAsync;
  final Future<bool> Function()? onRequestBillAsync;
  final List<ServiceRequest> activeRequests;
  final ValueChanged<String>? onCancelRequest;
  final bool isSubmitting;
  final String? errorMessage;
  final VoidCallback? onClose;
  final VoidCallback? onRetrySync;
  final bool initialRequestBill;

  static const List<String> quickReasons = [
    'Water Refill',
    'Extra Cutlery',
    'Table Cleaning',
    'General Assistance',
  ];

  const ServiceRequestModalOrganism({
    super.key,
    required this.tableNumber,
    required this.onCallWaiter,
    required this.onRequestBill,
    this.onCallWaiterAsync,
    this.onRequestBillAsync,
    this.activeRequests = const [],
    this.onCancelRequest,
    this.isSubmitting = false,
    this.errorMessage,
    this.onClose,
    this.onRetrySync,
    this.initialRequestBill = false,
  });

  @override
  State<ServiceRequestModalOrganism> createState() =>
      _ServiceRequestModalOrganismState();
}

class _ServiceRequestModalOrganismState
    extends State<ServiceRequestModalOrganism> {
  String? _selectedReason;
  bool _isSubmitted = false;
  bool _isDispatching = false;
  String? _localError;
  String _submittedMessage = '';
  Timer? _dismissTimer;

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  void _completeSubmission(String message) {
    setState(() {
      _isDispatching = false;
      _localError = null;
      _isSubmitted = true;
      _submittedMessage = message;
    });
    _dismissTimer?.cancel();
    _dismissTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        (widget.onClose ?? () => Navigator.of(context).maybePop())();
      }
    });
  }

  Future<void> _handleCallWaiter() async {
    if (_isSubmitted || _isDispatching || widget.isSubmitting) return;
    final reasonSuffix = _selectedReason != null
        ? ' (${_selectedReason!})'
        : '';
    final successMessage =
        'Waiter notified for Table ${widget.tableNumber}$reasonSuffix. Someone will be with you shortly.';

    if (widget.onCallWaiterAsync != null) {
      setState(() {
        _isDispatching = true;
        _localError = null;
      });
      final succeeded = await widget.onCallWaiterAsync!(_selectedReason);
      if (!mounted) return;
      if (succeeded) {
        _completeSubmission(successMessage);
      } else {
        setState(() {
          _isDispatching = false;
          _localError =
              widget.errorMessage ?? 'Unable to reach waitstaff. Please retry.';
        });
      }
      return;
    }

    widget.onCallWaiter(_selectedReason);
    _completeSubmission(successMessage);
  }

  Future<void> _handleRequestBill() async {
    if (_isSubmitted || _isDispatching || widget.isSubmitting) return;
    final successMessage =
        'Bill request sent for Table ${widget.tableNumber}. Staff will bring your receipt.';

    if (widget.onRequestBillAsync != null) {
      setState(() {
        _isDispatching = true;
        _localError = null;
      });
      final succeeded = await widget.onRequestBillAsync!();
      if (!mounted) return;
      if (succeeded) {
        _completeSubmission(successMessage);
      } else {
        setState(() {
          _isDispatching = false;
          _localError =
              widget.errorMessage ??
              'Unable to send bill request. Please retry.';
        });
      }
      return;
    }

    widget.onRequestBill();
    _completeSubmission(successMessage);
  }

  @override
  Widget build(BuildContext context) {
    final activeError = _localError ?? widget.errorMessage;
    final busy = _isDispatching || widget.isSubmitting;

    return Container(
      constraints: const BoxConstraints(maxHeight: 650),
      decoration: const BoxDecoration(
        color: AppColors.menuSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: _isSubmitted
          ? SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: _buildSuccessFeedback(),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const Divider(height: 1, color: AppColors.menuBorder),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.onRetrySync != null)
                          MaterialBanner(
                            backgroundColor: AppColors.menuCanvas,
                            dividerColor: AppColors.menuBorder,
                            content: const Text(
                              'Service requests may be out of date.',
                              style: TextStyle(color: AppColors.menuInk),
                            ),
                            actions: [
                              TextButton(
                                onPressed: widget.onRetrySync,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.menuAccent,
                                ),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        if (activeError != null) ...[
                          if (widget.onRetrySync != null)
                            const SizedBox(height: 12),
                          _buildErrorBanner(activeError),
                        ],
                        if (widget.activeRequests.isNotEmpty) ...[
                          if (activeError != null || widget.onRetrySync != null)
                            const SizedBox(height: 16),
                          _buildActiveRequestsSection(),
                          const SizedBox(height: 16),
                        ] else if (activeError != null ||
                            widget.onRetrySync != null)
                          const SizedBox(height: 16),
                        _buildCallWaiterSection(busy: busy),
                        const SizedBox(height: 16),
                        _buildRequestBillSection(busy: busy),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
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
              message,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFC62828),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveRequestsSection() {
    final visible = widget.activeRequests
        .where((r) => r.status != ServiceRequestStatus.cancelled)
        .toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.menuCanvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.menuBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Active Table Requests',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.menuInk,
            ),
          ),
          const SizedBox(height: 8),
          ...visible.map((req) {
            final title = req.type == ServiceRequestType.requestCheck
                ? 'Bill / Check Request'
                : (req.reason != null && req.reason!.isNotEmpty
                      ? 'Waiter: ${req.reason}'
                      : 'Call Waiter');
            final statusLabel = switch (req.status) {
              ServiceRequestStatus.pending => 'Pending',
              ServiceRequestStatus.acknowledged => 'Acknowledged',
              ServiceRequestStatus.completed => 'Completed',
              ServiceRequestStatus.cancelled => 'Cancelled',
            };
            final statusColor = switch (req.status) {
              ServiceRequestStatus.pending => AppColors.warning,
              ServiceRequestStatus.acknowledged => const Color(0xFF1976D2),
              ServiceRequestStatus.completed => AppColors.success,
              ServiceRequestStatus.cancelled => AppColors.menuMuted,
            };
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.menuInk,
                          ),
                        ),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (req.status == ServiceRequestStatus.pending &&
                      widget.onCancelRequest != null)
                    TextButton(
                      onPressed: () => widget.onCancelRequest!(req.id),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.menuAccent,
                      ),
                      child: const Text('Cancel'),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 8, 8),
      child: Row(
        children: [
          Text(
            'Service Request',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.menuInk,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (widget.tableNumber.isNotEmpty) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.menuSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.menuAccent),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedTableRound,
                    color: AppColors.menuAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'T${widget.tableNumber}',
                    style: const TextStyle(
                      color: AppColors.menuInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Spacer(),
          IconButton(
            onPressed: () {
              (widget.onClose ?? () => Navigator.of(context).maybePop())();
            },
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedCancel01,
              color: AppColors.menuMuted,
            ),
            tooltip: 'Close',
          ),
        ],
      ),
    );
  }

  Widget _buildCallWaiterSection({required bool busy}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.menuCanvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.menuBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.menuAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const HugeIcon(
                  icon: HugeIcons.strokeRoundedNotification03,
                  color: AppColors.menuAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Call Waiter',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.menuInk,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Select a reason or call directly:',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.menuMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ServiceRequestModalOrganism.quickReasons.map((reason) {
              final isSelected = _selectedReason == reason;
              return ChoiceChip(
                label: Text(reason),
                selected: isSelected,
                onSelected: busy
                    ? null
                    : (selected) {
                        setState(() {
                          _selectedReason = selected ? reason : null;
                        });
                      },
                selectedColor: AppColors.menuAccent.withValues(alpha: 0.14),
                backgroundColor: AppColors.menuSurface,
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? AppColors.menuAccent : AppColors.menuInk,
                ),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.menuAccent
                      : AppColors.menuBorder,
                  width: isSelected ? 1.5 : 1.0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                showCheckmark: false,
                avatar: isSelected
                    ? const HugeIcon(
                        icon: HugeIcons.strokeRoundedTick01,
                        size: 16,
                        color: AppColors.menuAccent,
                      )
                    : null,
                checkmarkColor: AppColors.menuAccent,
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: busy ? null : _handleCallWaiter,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.menuAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _selectedReason != null
                    ? 'Call Waiter for $_selectedReason'
                    : 'Call Waiter',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestBillSection({required bool busy}) {
    final isHighlighted = widget.initialRequestBill;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlighted
            ? AppColors.menuAccent.withValues(alpha: 0.08)
            : AppColors.menuCanvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted ? AppColors.menuAccent : AppColors.menuBorder,
          width: isHighlighted ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? AppColors.menuAccent.withValues(alpha: 0.12)
                      : AppColors.menuBorder.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedInvoice01,
                  color: isHighlighted
                      ? AppColors.menuAccent
                      : AppColors.menuInk,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Request Bill',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.menuInk,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Ready to wrap up your meal?',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.menuMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Staff will bring the physical check to Table ${widget.tableNumber}.',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.menuMuted,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: busy ? null : _handleRequestBill,
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedInvoice01,
                size: 18,
              ),
              label: const Text(
                'Request Bill',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: isHighlighted
                    ? AppColors.menuAccent
                    : AppColors.menuInk,
                side: BorderSide(
                  color: isHighlighted
                      ? AppColors.menuAccent
                      : AppColors.menuInk,
                  width: 1.2,
                ),
                minimumSize: const Size(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessFeedback() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5E9),
              shape: BoxShape.circle,
            ),
            child: const HugeIcon(
              icon: HugeIcons.strokeRoundedCheckmarkCircle02,
              color: AppColors.success,
              size: 42,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Request Sent!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.menuInk,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _submittedMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.menuMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              _dismissTimer?.cancel();
              (widget.onClose ?? () => Navigator.of(context).maybePop())();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.menuAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Done',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
