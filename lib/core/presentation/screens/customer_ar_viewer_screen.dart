import 'package:flutter/material.dart';
import '../../../features/ar_viewer/controllers/customer_ar_viewer_controller.dart';
import '../../../features/ar_viewer/presentation/widgets/ar_viewer_header.dart';
import '../../../features/ar_viewer/presentation/widgets/category_pill_bar.dart';
import '../../../features/ar_viewer/presentation/widgets/dish_3d_stage.dart';
import '../../../features/ar_viewer/presentation/widgets/floating_dish_card.dart';
import '../../../features/ar_viewer/presentation/widgets/cart_floating_action_button.dart';
import '../../../features/ar_viewer/presentation/widgets/cart_bottom_sheet.dart';
import '../../../features/ar_viewer/presentation/widgets/studio_backdrop_view.dart';
import '../../../features/ar_viewer/services/camera_permission_adapter.dart';
import '../../../features/ar_viewer/services/model_viewer_adapter.dart';
import '../../../features/ar_viewer/services/order_storage_adapter.dart';
import '../../domain/models/venue_theme.dart';
import '../../gateway/tablelens_gateway.dart';
import '../tablelens_gateway_scope.dart';
import 'venue_not_found_screen.dart';
import 'table_not_found_screen.dart';

/// Customer-facing AR Menu Viewer screen (/v/:slug/table/:id).
/// Hydrates venue details, active theme tokens, categories, and dishes.
/// Overlays 3D GLB dish models on camera feed with swipe gestures,
/// category switching, Studio 3D Backdrop Mode, and high-res photo fallback.
/// Provides persistent Floating Cart FAB, cart bottom sheet review,
/// and order submission dispatch.
class CustomerArViewerScreen extends StatefulWidget {
  final String venueSlug;
  final int tableNumber;
  final TableLensGateway? gateway;
  final CameraPermissionAdapter? cameraAdapter;
  final ModelViewerAdapter? modelViewerAdapter;
  final OrderStorageAdapter? storageAdapter;

  const CustomerArViewerScreen({
    super.key,
    required this.venueSlug,
    required this.tableNumber,
    this.gateway,
    this.cameraAdapter,
    this.modelViewerAdapter,
    this.storageAdapter,
  });

  @override
  State<CustomerArViewerScreen> createState() => _CustomerArViewerScreenState();
}

class _CustomerArViewerScreenState extends State<CustomerArViewerScreen> {
  CustomerArViewerController? _controller;
  bool _isLoading = true;
  bool _venueNotFound = false;
  bool _tableNotFound = false;
  String _venueName = '';
  double _horizontalDragDistance = 0.0;
  late final CameraPermissionAdapter _cameraAdapter;
  late final ModelViewerAdapter _modelViewerAdapter;

  @override
  void initState() {
    super.initState();
    _cameraAdapter = widget.cameraAdapter ?? const DefaultCameraPermissionAdapter();
    _modelViewerAdapter = widget.modelViewerAdapter ?? const DefaultModelViewerAdapter();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isLoading && _controller == null && !_venueNotFound && !_tableNotFound) {
      _hydrateData();
    }
  }

  Future<void> _hydrateData() async {
    final gateway = widget.gateway ?? TableLensGatewayScope.maybeOf(context);
    if (gateway == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    // 1. Resolve venue by slug
    final venue = await gateway.authService.getVenueBySlug(widget.venueSlug);
    if (!mounted) return;

    if (venue == null) {
      setState(() {
        _venueNotFound = true;
        _isLoading = false;
      });
      return;
    }

    // 2. Resolve table by table number
    final table = await gateway.tableRepository.getTableByNumber(
      venueId: venue.id,
      tableNumber: widget.tableNumber,
    );
    if (!mounted) return;

    if (table == null) {
      setState(() {
        _tableNotFound = true;
        _venueName = venue.name;
        _isLoading = false;
      });
      return;
    }

    // 3. Hydrate categories and dishes
    final categories = await gateway.menuRepository.getCategories(venue.id);
    final dishes = await gateway.menuRepository.getDishes(venue.id);
    if (!mounted) return;

    // 4. Resolve white-label theme
    String? logoUrl;
    if (venue.logoPath != null && venue.logoPath!.trim().isNotEmpty) {
      logoUrl = gateway.storageService.getAssetPublicUrl(
        bucket: 'venue-assets',
        path: venue.logoPath!,
      );
    }

    final theme = VenueTheme(
      primaryColorHex: venue.primaryColor,
      logoPath: venue.logoPath,
      logoUrl: logoUrl,
    );

    // 5. Initialize controller with order repository & storage adapter
    final controller = CustomerArViewerController(
      venue: venue,
      table: table,
      theme: theme,
      categories: categories,
      dishes: dishes,
      orderRepository: gateway.orderRepository,
      storageAdapter: widget.storageAdapter ?? OrderStorageAdapter.defaultAdapter(),
    );

    // 6. Check existing cached order in localStorage from previous session or rescan
    await controller.hydrateExistingOrder();

    // 7. Request camera permission
    final granted = await _cameraAdapter.requestCameraPermission();
    if (!granted) {
      controller.setCameraPermission(granted: false);
    }

    if (mounted) {
      setState(() {
        _controller = controller;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFFFF5722),
          ),
        ),
      );
    }

    if (_venueNotFound) {
      return VenueNotFoundScreen(venueSlug: widget.venueSlug);
    }

    if (_tableNotFound) {
      return TableNotFoundScreen(
        venueName: _venueName,
        tableNumber: widget.tableNumber,
      );
    }

    final controller = _controller!;
    final gateway = widget.gateway ?? TableLensGatewayScope.maybeOf(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final currentDish = controller.currentDish;

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) {
              _horizontalDragDistance = 0.0;
            },
            onHorizontalDragUpdate: (details) {
              _horizontalDragDistance += details.primaryDelta ?? 0.0;
            },
            onHorizontalDragEnd: (details) {
              controller.handleSwipe(
                dragDistance: _horizontalDragDistance,
                velocity: details.velocity,
              );
              _horizontalDragDistance = 0.0;
            },
            child: Stack(
              children: [
                // Layer 1: Background Feed (Camera or Studio 3D Backdrop Mode)
                Positioned.fill(
                  child: controller.isStudioBackdropMode
                      ? const StudioBackdropView()
                      : _buildCameraFeedLayer(),
                ),

                // Layer 2: 3D Model Stage or Photo Fallback (48% y-offset)
                if (currentDish != null && gateway != null)
                  Positioned.fill(
                    child: Dish3dStage(
                      dish: currentDish,
                      storageService: gateway.storageService,
                      modelViewerAdapter: _modelViewerAdapter,
                    ),
                  )
                else
                  const Center(
                    child: Text(
                      'No dishes available in this category',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),

                // Layer 3: Top Header and Category Pill Bar
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ArViewerHeader(
                          venue: controller.venue,
                          table: controller.table,
                          theme: controller.theme,
                          isStudioMode: controller.isStudioBackdropMode,
                          onToggleMode: controller.toggleStudioBackdropMode,
                        ),
                        const SizedBox(height: 4),
                        CategoryPillBar(
                          categories: controller.categories,
                          activeIndex: controller.activeCategoryIndex,
                          theme: controller.theme,
                          onSelectCategory: controller.selectCategory,
                        ),
                      ],
                    ),
                  ),
                ),

                // Layer 4: Rescan / Existing Active Order Notification Banner
                if (controller.activeOrder != null)
                  Positioned(
                    top: 132,
                    left: 16,
                    right: 16,
                    child: SafeArea(
                      child: Container(
                        key: const ValueKey('active-order-banner'),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xEE1E293B),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF10B981).withOpacity(0.5)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.soup_kitchen_outlined, color: Color(0xFF10B981), size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Order in Kitchen (Table ${controller.activeOrder!.tableNumber})',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Est. prep time: 15–20 mins',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.7),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              key: const ValueKey('view-active-order-button'),
                              onPressed: () {
                                CartBottomSheet.show(
                                  context: context,
                                  controller: controller,
                                  theme: controller.theme,
                                );
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF6EE7B7),
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              ),
                              child: const Text('View Order', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Layer 5: Screen-level Retry Banner (if submission failed and cart has items)
                if (controller.submissionError != null && controller.cartItems.isNotEmpty)
                  Positioned(
                    top: 132,
                    left: 16,
                    right: 16,
                    child: SafeArea(
                      child: Container(
                        key: const ValueKey('screen-retry-banner'),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withOpacity(0.95),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.wifi_off, color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                controller.submissionError!,
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                            TextButton(
                              onPressed: () => controller.retrySubmitOrder(),
                              style: TextButton.styleFrom(foregroundColor: Colors.white),
                              child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Layer 6: Bottom Floating Frosted Glass Dish Card
                if (currentDish != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: FloatingDishCard(
                        dish: currentDish,
                        theme: controller.theme,
                        totalDishesInCategory: controller.currentCategoryDishes.length,
                        currentDishIndex: controller.activeDishIndex,
                        onAddToCart: () {
                          controller.addToCart(currentDish);
                        },
                      ),
                    ),
                  ),

                // Layer 7: Floating Cart FAB with animated badge at bottom-right
                Positioned(
                  right: 20,
                  bottom: currentDish != null ? 190 : 28,
                  child: SafeArea(
                    child: CartFloatingActionButton(
                      controller: controller,
                      theme: controller.theme,
                      onPressed: () {
                        CartBottomSheet.show(
                          context: context,
                          controller: controller,
                          theme: controller.theme,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCameraFeedLayer() {
    return Container(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ambient camera grid background
          CustomPaint(
            painter: _CameraGridPainter(),
          ),
          // Subtle lens vignette overlay
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.2,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.5),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1.0;

    // Subtle 3x3 reticle
    final thirdW = size.width / 3;
    final thirdH = size.height / 3;

    canvas.drawLine(Offset(thirdW, 0), Offset(thirdW, size.height), paint);
    canvas.drawLine(Offset(thirdW * 2, 0), Offset(thirdW * 2, size.height), paint);
    canvas.drawLine(Offset(0, thirdH), Offset(size.width, thirdH), paint);
    canvas.drawLine(Offset(0, thirdH * 2), Offset(size.width, thirdH * 2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
