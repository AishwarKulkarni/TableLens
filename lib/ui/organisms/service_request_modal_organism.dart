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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isSubmitted)
              _buildSuccessFeedback()
            else ...[
              _buildHeader(),
              if (widget.onRetrySync != null)
                MaterialBanner(
                  content: const Text('Service requests may be out of date.'),
                  actions: [
                    TextButton(
                      onPressed: widget.onRetrySync,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              if (activeError != null) ...[
                const SizedBox(height: 12),
                _buildErrorBanner(activeError),
              ],
              if (widget.activeRequests.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildActiveRequestsSection(),
              ],
              const SizedBox(height: 20),
              _buildCallWaiterSection(busy: busy),
              const SizedBox(height: 16),
              _buildRequestBillSection(busy: busy),
            ],
          ],
        ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Active Table Requests',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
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
              ServiceRequestStatus.cancelled => AppColors.textSecondary,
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
                            color: AppColors.textPrimary,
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Service Request',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Table ${widget.tableNumber}',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            (widget.onClose ?? () => Navigator.of(context).maybePop())();
          },
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedCancel01,
            color: AppColors.textSecondary,
          ),
          tooltip: 'Close',
        ),
      ],
    );
  }

  Widget _buildCallWaiterSection({required bool busy}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const HugeIcon(
                  icon: HugeIcons.strokeRoundedNotification03,
                  color: AppColors.primary,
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
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Select a reason or call directly:',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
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
                selectedColor: AppColors.primaryLight,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                showCheckmark: false,
                avatar: isSelected
                    ? const HugeIcon(
                        icon: HugeIcons.strokeRoundedTick01,
                        size: 16,
                      )
                    : null,
                checkmarkColor: AppColors.primary,
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: busy ? null : _handleCallWaiter,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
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
        color: isHighlighted ? const Color(0xFFFBF6F9) : AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted ? AppColors.primary : AppColors.border,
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
                      ? AppColors.primaryLight
                      : const Color(0xFFE2E4E9),
                  shape: BoxShape.circle,
                ),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedInvoice01,
                  color: isHighlighted ? AppColors.primary : AppColors.charcoal,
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
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Ready to wrap up your meal?',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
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
              color: AppColors.textSecondary,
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
                foregroundColor: AppColors.charcoal,
                side: const BorderSide(color: AppColors.charcoal, width: 1.2),
                padding: const EdgeInsets.symmetric(vertical: 13),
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
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _submittedMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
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
              backgroundColor: AppColors.primary,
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
