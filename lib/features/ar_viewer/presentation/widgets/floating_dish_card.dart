import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/domain/models/dish.dart';
import '../../../../core/domain/models/venue_theme.dart';
import '../../../../core/utils/menu_pricing.dart';

/// Frosted glass bottom card displaying dish details, price, availability,
/// category pagination dots, and add-to-cart affordance with animated transitions.
class FloatingDishCard extends StatelessWidget {
  final Dish dish;
  final VenueTheme theme;
  final int totalDishesInCategory;
  final int currentDishIndex;
  final VoidCallback? onAddToCart;

  const FloatingDishCard({
    super.key,
    required this.dish,
    required this.theme,
    required this.totalDishesInCategory,
    required this.currentDishIndex,
    this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final isSoldOut = !dish.isAvailable;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      decoration: BoxDecoration(
        color: const Color(0xCC1A1A1E), // rgba(26, 26, 30, 0.80)
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.12), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.0, 0.05),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey('dish-card-${dish.id}'),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Title, Sold Out tag, and Price
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isSoldOut) ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444).withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFEF4444).withOpacity(0.5),
                                    ),
                                  ),
                                  child: const Text(
                                    'Sold Out',
                                    style: TextStyle(
                                      color: Color(0xFFFCA5A5),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                              Text(
                                dish.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          MenuPricing.formatPaise(dish.priceInPaise),
                          style: TextStyle(
                            color: theme.primaryColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),

                    // Row 2: Description
                    if (dish.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        dish.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFA0A0A8),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Row 3: Pagination indicators and Add to Cart action button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Dish index dots (● ○ ○)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(totalDishesInCategory, (index) {
                            final isActive = index == currentDishIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(right: 5),
                              width: isActive ? 16 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? theme.primaryColor
                                    : Colors.white.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            );
                          }),
                        ),

                        // Add button
                        ElevatedButton(
                          key: const ValueKey('add-to-cart-button'),
                          onPressed: isSoldOut ? null : onAddToCart ?? () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: theme.onPrimary,
                            disabledBackgroundColor: Colors.white.withOpacity(0.08),
                            disabledForegroundColor: Colors.white38,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            isSoldOut ? 'Sold Out' : '+ Add',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
