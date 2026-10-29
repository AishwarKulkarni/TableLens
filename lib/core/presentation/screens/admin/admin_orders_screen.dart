import 'package:flutter/material.dart';
import '../../../../features/admin/controllers/admin_orders_controller.dart';
import '../../../../features/admin/presentation/widgets/admin_orders_data_table.dart';
import '../../../../features/admin/presentation/widgets/admin_orders_filter_bar.dart';
import '../../../../features/admin/presentation/widgets/admin_orders_pagination_bar.dart';
import '../../../../features/admin/services/csv_download_adapter.dart';
import '../../../gateway/tablelens_gateway.dart';
import '../../tablelens_gateway_scope.dart';

/// Admin Order History & Financial CSV Reporting Screen (/admin/orders).
/// Provides a responsive paginated audit table, date & table filtering,
/// line item snapshot inspection, and client-side CSV downloads.
class AdminOrdersScreen extends StatefulWidget {
  final TableLensGateway? gateway;
  final String? venueId;
  final CsvDownloadAdapter? downloadAdapter;
  final AdminOrdersController? controller;

  const AdminOrdersScreen({
    super.key,
    this.gateway,
    this.venueId,
    this.downloadAdapter,
    this.controller,
  });

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  AdminOrdersController? _controller;
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _initController();
      _isInitialized = true;
    }
  }

  void _initController() {
    if (widget.controller != null) {
      _controller = widget.controller;
      return;
    }

    final gateway = widget.gateway ?? TableLensGatewayScope.maybeOf(context);
    if (gateway == null) return;

    final venueId = widget.venueId ?? gateway.authService.currentVenueId ?? 'v-demo-kitchen';

    _controller = AdminOrdersController(
      gateway: gateway,
      venueId: venueId,
      downloadAdapter: widget.downloadAdapter,
    );

    _controller!.initialize();
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListenableBuilder(
      listenable: _controller!,
      builder: (context, _) {
        final controller = _controller!;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header & Breadcrumb
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          'Admin > Order History',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text('•', style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
                        Text(
                          'Admin Order History & Reporting',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Order History & Audit',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Audit historical customer orders and download financial CSV reports.',
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 20),

                    // Filter Bar
                    AdminOrdersFilterBar(
                      controller: controller,
                      onExportSuccess: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('CSV export downloaded successfully'),
                            backgroundColor: Color(0xFF166534),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Main Content Area
                    if (controller.isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 64),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (controller.errorMessage != null)
                      _buildErrorCard(controller)
                    else if (controller.orders.isEmpty)
                      _buildEmptyCard()
                    else ...[
                      AdminOrdersDataTable(orders: controller.orders),
                      AdminOrdersPaginationBar(controller: controller),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorCard(AdminOrdersController controller) {
    return Card(
      elevation: 0,
      color: const Color(0xFFFEF2F2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFFECACA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.error_outline, color: Color(0xFFDC2626)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    controller.errorMessage ?? 'An unknown error occurred.',
                    style: const TextStyle(color: Color(0xFF991B1B), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => controller.loadOrders(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Card(
      key: const Key('orders_empty_state'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.receipt_long_outlined, size: 52, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              const Text(
                'No orders found matching the selected filters.',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 6),
              Text(
                'Try adjusting the date range, table, or status filter.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
