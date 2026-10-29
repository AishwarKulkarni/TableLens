import 'package:flutter/material.dart';
import '../../../../core/domain/models/venue_theme.dart';
import '../../controllers/customer_ar_viewer_controller.dart';

/// Floating Cart Action Button positioned at bottom-right of Customer AR Viewer.
/// Displays shopping cart icon and an animated badge showing the current total item count.
class CartFloatingActionButton extends StatefulWidget {
  final CustomerArViewerController controller;
  final VenueTheme theme;
  final VoidCallback onPressed;

  const CartFloatingActionButton({
    super.key,
    required this.controller,
    required this.theme,
    required this.onPressed,
  });

  @override
  State<CartFloatingActionButton> createState() => _CartFloatingActionButtonState();
}

class _CartFloatingActionButtonState extends State<CartFloatingActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _lastCount = widget.controller.cartItemCount;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.25), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didUpdateWidget(covariant CartFloatingActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller.cartItemCount != _lastCount) {
      _lastCount = widget.controller.cartItemCount;
      _animController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.controller.cartItemCount;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          FloatingActionButton(
            key: const ValueKey('cart-fab'),
            heroTag: 'customer-cart-fab',
            onPressed: widget.onPressed,
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1E293B),
            elevation: 8,
            shape: const CircleBorder(),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 26,
            ),
          ),
          Positioned(
            top: -4,
            right: -4,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: Container(
                key: ValueKey('cart-badge-$count'),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                decoration: BoxDecoration(
                  color: widget.theme.primaryColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '$count',
                  key: const ValueKey('cart-badge'),
                  style: TextStyle(
                    color: widget.theme.onPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
