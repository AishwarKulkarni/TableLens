import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/service_request.dart';
import '../../domain/entities/table_order.dart';
import '../atoms/app_colors.dart';
import '../atoms/price_tag_atom.dart';
import '../atoms/service_request_badge_atom.dart';
import '../molecules/category_pill_molecule.dart';
import '../molecules/staff_order_round_card_molecule.dart';

enum _QueueStatusFilter { all, dispatched, inPreparation, served }

class KitchenOrderQueueOrganism extends StatefulWidget {
  final Map<String, List<TableOrder>> ordersGroupedByTable;
  final Map<String, ServiceRequest> billRequestsByTable;
  final Set<String> tablesReadyToSettle;
  final Set<String> busyOrderIds;
  final Set<String> busySettlementTables;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<TableOrder> onAdvanceOrder;
  final ValueChanged<String> onSettleTable;
  final VoidCallback? onRetry;
  final VoidCallback? onDismissError;

  const KitchenOrderQueueOrganism({
    super.key,
    required this.ordersGroupedByTable,
    required this.billRequestsByTable,
    required this.tablesReadyToSettle,
    this.busyOrderIds = const {},
    this.busySettlementTables = const {},
    this.isLoading = false,
    this.errorMessage,
    required this.onAdvanceOrder,
    required this.onSettleTable,
    this.onRetry,
    this.onDismissError,
  });

  @override
  State<KitchenOrderQueueOrganism> createState() =>
      _KitchenOrderQueueOrganismState();
}

class _KitchenOrderQueueOrganismState extends State<KitchenOrderQueueOrganism> {
  _QueueStatusFilter _filter = _QueueStatusFilter.all;

  bool _matchesFilter(TableOrder order) {
    switch (_filter) {
      case _QueueStatusFilter.all:
        return order.status != OrderStatus.paid;
      case _QueueStatusFilter.dispatched:
        return order.status == OrderStatus.dispatched;
      case _QueueStatusFilter.inPreparation:
        return order.status == OrderStatus.inPreparation;
      case _QueueStatusFilter.served:
        return order.status == OrderStatus.served;
    }
  }

  String _filterLabel(_QueueStatusFilter filter) {
    switch (filter) {
      case _QueueStatusFilter.all:
        return 'All';
      case _QueueStatusFilter.dispatched:
        return 'Dispatched';
      case _QueueStatusFilter.inPreparation:
        return 'In Preparation';
      case _QueueStatusFilter.served:
        return 'Served';
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredEntries = <MapEntry<String, List<TableOrder>>>[];
    for (final entry in widget.ordersGroupedByTable.entries) {
      final matching = entry.value.where(_matchesFilter).toList();
      if (matching.isNotEmpty) {
        filteredEntries.add(MapEntry(entry.key, matching));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _QueueStatusFilter.values.map((filter) {
              final selected = _filter == filter;
              return CategoryPillMolecule(
                label: _filterLabel(filter),
                isSelected: selected,
                onTap: () {
                  setState(() {
                    _filter = filter;
                  });
                },
              );
            }).toList(),
          ),
        ),
        if (widget.errorMessage != null &&
            widget.errorMessage!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: _ErrorRetryBanner(
              message: widget.errorMessage!,
              onRetry: widget.onRetry,
              onDismiss: widget.onDismissError,
            ),
          ),
        Expanded(child: _buildBody(filteredEntries)),
      ],
    );
  }

  Widget _buildBody(List<MapEntry<String, List<TableOrder>>> filteredEntries) {
    if (widget.isLoading && widget.ordersGroupedByTable.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.menuAccent),
        ),
      );
    }

    if (filteredEntries.isEmpty) {
      final isFiltered =
          _filter != _QueueStatusFilter.all &&
          widget.ordersGroupedByTable.isNotEmpty;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: const HugeIcon(
                  icon: HugeIcons.strokeRoundedChefHat,
                  size: 48,
                  color: AppColors.menuMuted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isFiltered
                    ? 'No orders matching "${_filterLabel(_filter)}"'
                    : 'No active kitchen orders',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.menuInk,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                isFiltered
                    ? 'Switch filter to "All" to view other active rounds.'
                    : 'New guest rounds will appear here in real time.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.menuMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;
        if (!isWide) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: filteredEntries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) =>
                _buildTableGroup(filteredEntries[index]),
          );
        }

        final columnCount = constraints.maxWidth >= 1240 ? 3 : 2;
        const spacing = 16.0;
        final cardWidth =
            (constraints.maxWidth - 32 - spacing * (columnCount - 1)) /
            columnCount;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: filteredEntries.map((entry) {
              return SizedBox(
                width: cardWidth,
                child: _buildTableGroup(entry),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildTableGroup(MapEntry<String, List<TableOrder>> entry) {
    return _TableSessionGroupCard(
      tableNumber: entry.key,
      rounds: entry.value,
      allTableRounds: widget.ordersGroupedByTable[entry.key]!,
      billRequest: widget.billRequestsByTable[entry.key],
      canSettle: widget.tablesReadyToSettle.contains(entry.key),
      busyOrderIds: widget.busyOrderIds,
      isSettling: widget.busySettlementTables.contains(entry.key),
      onAdvanceOrder: widget.onAdvanceOrder,
      onSettle: () => widget.onSettleTable(entry.key),
    );
  }
}

class _TableSessionGroupCard extends StatelessWidget {
  final String tableNumber;
  final List<TableOrder> rounds;
  final List<TableOrder> allTableRounds;
  final ServiceRequest? billRequest;
  final bool canSettle;
  final Set<String> busyOrderIds;
  final bool isSettling;
  final ValueChanged<TableOrder> onAdvanceOrder;
  final VoidCallback onSettle;

  const _TableSessionGroupCard({
    required this.tableNumber,
    required this.rounds,
    required this.allTableRounds,
    required this.billRequest,
    required this.canSettle,
    required this.busyOrderIds,
    required this.isSettling,
    required this.onAdvanceOrder,
    required this.onSettle,
  });

  @override
  Widget build(BuildContext context) {
    final activeTotal = allTableRounds.fold<double>(
      0.0,
      (sum, order) => sum + order.totalAmount,
    );
    final bill = billRequest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.menuAccentLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.menuAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedTableRound,
                    size: 16,
                    color: AppColors.menuAccent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Table $tableNumber',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.menuAccent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${allTableRounds.length} ${allTableRounds.length == 1 ? 'round' : 'rounds'}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.menuMuted,
              ),
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Active Total',
                  style: TextStyle(fontSize: 11, color: AppColors.menuMuted),
                ),
                PriceTagAtom(
                  price: activeTotal,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.menuInk,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (bill == null)
              const Spacer()
            else ...[
              Expanded(
                child: ServiceRequestBadgeAtom(
                  type: bill.type,
                  status: bill.status,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
            ],
            FilledButton(
              onPressed: canSettle && !isSettling ? onSettle : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.menuAccent,
              ),
              child: Text(isSettling ? 'Settling…' : 'Mark Settled'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < rounds.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          StaffOrderRoundCardMolecule(
            order: rounds[i],
            isBusy: busyOrderIds.contains(rounds[i].id),
            onAdvance: () => onAdvanceOrder(rounds[i]),
          ),
        ],
      ],
    );
  }
}

class _ErrorRetryBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  const _ErrorRetryBanner({
    required this.message,
    this.onRetry,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
              message,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFC62828),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedCancel01,
                size: 18,
              ),
              color: const Color(0xFFC62828),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}
