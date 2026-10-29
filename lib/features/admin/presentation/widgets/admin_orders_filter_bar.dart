import 'package:flutter/material.dart';
import '../../../../core/domain/models/order.dart';
import '../../controllers/admin_orders_controller.dart';

/// Filter bar providing date presets, table selection, status filtering, and CSV export.
class AdminOrdersFilterBar extends StatelessWidget {
  final AdminOrdersController controller;
  final VoidCallback? onExportSuccess;

  const AdminOrdersFilterBar({
    super.key,
    required this.controller,
    this.onExportSuccess,
  });

  Future<void> _handleDatePresetChange(BuildContext context, DateFilterPreset preset) async {
    if (preset == DateFilterPreset.custom) {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(now.year + 1),
        initialDateRange: controller.customStartDate != null && controller.customEndDate != null
            ? DateTimeRange(start: controller.customStartDate!, end: controller.customEndDate!)
            : DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
      );
      if (picked != null) {
        await controller.setCustomDateRange(
          DateTime(picked.start.year, picked.start.month, picked.start.day, 0, 0, 0),
          DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59, 999),
        );
      }
    } else {
      await controller.setDatePreset(preset);
    }
  }

  Future<void> _handleExport(BuildContext context) async {
    await controller.exportCsv();
    if (controller.errorMessage == null && onExportSuccess != null) {
      onExportSuccess!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Date Preset Dropdown
                _buildFilterItem(
                  label: 'Date Range',
                  child: DropdownButton<DateFilterPreset>(
                    key: const Key('date_preset_dropdown'),
                    value: controller.datePreset,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    onChanged: (preset) {
                      if (preset != null) {
                        _handleDatePresetChange(context, preset);
                      }
                    },
                    items: DateFilterPreset.values.map((preset) {
                      return DropdownMenuItem<DateFilterPreset>(
                        value: preset,
                        child: Text(preset.label, style: const TextStyle(fontSize: 14)),
                      );
                    }).toList(),
                  ),
                ),

                // Table Filter Dropdown
                _buildFilterItem(
                  label: 'Table',
                  child: DropdownButton<String?>(
                    key: const Key('table_filter_dropdown'),
                    value: controller.selectedTableId,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    onChanged: (tableId) => controller.setTableFilter(tableId),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All Tables', style: TextStyle(fontSize: 14)),
                      ),
                      ...controller.availableTables.map((t) {
                        return DropdownMenuItem<String?>(
                          value: t.id,
                          child: Text('Table ${t.tableNumber}', style: const TextStyle(fontSize: 14)),
                        );
                      }),
                    ],
                  ),
                ),

                // Status Filter Dropdown
                _buildFilterItem(
                  label: 'Status',
                  child: DropdownButton<OrderStatus?>(
                    key: const Key('status_filter_dropdown'),
                    value: controller.selectedStatus,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    onChanged: (status) => controller.setStatusFilter(status),
                    items: const [
                      DropdownMenuItem<OrderStatus?>(
                        value: null,
                        child: Text('All Statuses', style: TextStyle(fontSize: 14)),
                      ),
                      DropdownMenuItem<OrderStatus?>(
                        value: OrderStatus.pending,
                        child: Text('Pending', style: TextStyle(fontSize: 14)),
                      ),
                      DropdownMenuItem<OrderStatus?>(
                        value: OrderStatus.done,
                        child: Text('Done', style: TextStyle(fontSize: 14)),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Export CSV Button
            ElevatedButton.icon(
              key: const Key('export_csv_btn'),
              onPressed: controller.isExportingCsv ? null : () => _handleExport(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: controller.isExportingCsv
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.file_download_outlined, size: 18),
              label: const Text('Export CSV', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterItem({required String label, required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
          child,
        ],
      ),
    );
  }
}
