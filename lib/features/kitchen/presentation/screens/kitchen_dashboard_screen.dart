import 'package:flutter/material.dart';
import 'package:ar_menu/core/gateway/tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import '../../controllers/kitchen_dashboard_controller.dart';
import '../widgets/kitchen_theme.dart';
import '../widgets/kitchen_header_bar.dart';
import '../widgets/order_card.dart';
import '../widgets/empty_kitchen_view.dart';
import '../widgets/start_shift_dialog.dart';

/// Back-of-house Kitchen Dashboard screen displaying real-time FIFO order queue,
/// color-coded timers, audio alerts, and fullscreen mode.
class KitchenDashboardScreen extends StatefulWidget {
  final TableLensGateway? gateway;
  final KitchenDashboardController? controller;

  const KitchenDashboardScreen({
    super.key,
    this.gateway,
    this.controller,
  });

  @override
  State<KitchenDashboardScreen> createState() => _KitchenDashboardScreenState();
}

class _KitchenDashboardScreenState extends State<KitchenDashboardScreen> {
  KitchenDashboardController? _controller;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initController();
      _initialized = true;
    }
  }

  void _initController() {
    if (widget.controller != null) {
      _controller = widget.controller;
      _controller!.addListener(_onControllerUpdate);
      return;
    }

    final effectiveGateway = widget.gateway ?? TableLensGatewayScope.maybeOf(context);
    if (effectiveGateway == null) {
      return;
    }
    final venueId = effectiveGateway.authService.currentVenueId ?? 'v-demo-kitchen';

    _controller = KitchenDashboardController(
      gateway: effectiveGateway,
      venueId: venueId,
    );
    _controller!.addListener(_onControllerUpdate);
    _controller!.initialize();
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller?.removeListener(_onControllerUpdate);
      _controller?.dispose();
    } else {
      _controller?.removeListener(_onControllerUpdate);
    }
    super.dispose();
  }

  int _computeColumnCount(double width) {
    if (width < 768) return 1;
    if (width < 1200) return 2;
    if (width < 1800) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return const Scaffold(
        backgroundColor: KitchenTheme.background,
        body: Center(child: CircularProgressIndicator(color: KitchenTheme.normalGreen)),
      );
    }

    return Scaffold(
      backgroundColor: KitchenTheme.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Header Bar
                KitchenHeaderBar(
                  venueName: controller.venueName,
                  formattedTime: controller.formatClockTime(controller.currentTime),
                  connectionStatus: controller.connectionStatus,
                  isMuted: controller.isMuted,
                  completedCount: controller.completedCount,
                  onToggleSound: controller.toggleSound,
                  onToggleFullscreen: controller.toggleFullscreen,
                  onRefresh: controller.refresh,
                  onOpenHistory: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Order history drawer will be available in T020.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),

                // Main Queue Area
                Expanded(
                  child: controller.pendingOrders.isEmpty
                      ? EmptyKitchenView(
                          currentTime: controller.currentTime,
                          formattedTime: controller.formatClockTime(controller.currentTime),
                          formattedDate: controller.formatDate(controller.currentTime),
                          connectionStatus: controller.connectionStatus,
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final columnCount = _computeColumnCount(constraints.maxWidth);
                            final pending = controller.pendingOrders;

                            return GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columnCount,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                mainAxisExtent: 420,
                              ),
                              itemCount: pending.length,
                              itemBuilder: (context, index) {
                                final order = pending[index];
                                final elapsed = controller.getElapsedWaitTime(order.submittedAt);
                                final urgency = controller.getUrgency(order.submittedAt);
                                final formattedWaitTime = controller.formatElapsedWaitTime(elapsed);

                                return OrderCard(
                                  key: ValueKey(order.id),
                                  order: order,
                                  position: index + 1,
                                  elapsedDuration: elapsed,
                                  urgency: urgency,
                                  formattedWaitTime: formattedWaitTime,
                                  isItemPlated: controller.isItemPlated,
                                  onToggleItemPlated: controller.toggleItemPlated,
                                  onMarkDone: () => controller.markOrderDone(order.id),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),

          // "Start Shift" Autoplay Audio Unlock Modal
          if (!controller.isShiftStarted)
            Container(
              color: Colors.black.withValues(alpha: 0.75),
              alignment: Alignment.center,
              child: StartShiftDialog(
                onStartShift: controller.startShift,
              ),
            ),
        ],
      ),
    );
  }
}
