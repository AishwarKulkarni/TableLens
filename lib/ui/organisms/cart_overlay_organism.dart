import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/price_tag_atom.dart';
import '../molecules/cart_item_row_molecule.dart';
import '../molecules/cart_suggestion_molecule.dart';

class CartOverlayOrganism extends StatelessWidget {
  final List<CartItem> items;
  final List<MenuItem> suggestions;
  final String tableNumber;
  final double totalAmount;
  final bool isSubmitting;
  final String? errorMessage;
  final VoidCallback? onDismissError;
  final void Function(String itemId, int newQuantity) onUpdateQuantity;
  final ValueChanged<CartItem> onEditItem;
  final ValueChanged<MenuItem>? onAddSuggestion;
  final VoidCallback? onBrowseMenu;
  final VoidCallback onClearCart;
  final VoidCallback onSubmitOrder;
  final VoidCallback onClose;

  const CartOverlayOrganism({
    super.key,
    required this.items,
    this.suggestions = const [],
    required this.tableNumber,
    required this.totalAmount,
    required this.isSubmitting,
    this.errorMessage,
    this.onDismissError,
    required this.onUpdateQuantity,
    required this.onEditItem,
    this.onAddSuggestion,
    this.onBrowseMenu,
    required this.onClearCart,
    required this.onSubmitOrder,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ColoredBox(
        color: AppColors.menuSurface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 16, 6),
              child: Center(
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 10.0),
                      child: Text(
                        'Cart',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.menuInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    if (tableNumber.isNotEmpty) ...[
                      SizedBox(width: 10),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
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
                              'T$tableNumber',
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
                    Spacer(),
                    if (items.isNotEmpty)
                      TextButton(
                        onPressed: isSubmitting ? null : onClearCart,
                        child: const Text(
                          'Clear',
                          style: TextStyle(color: AppColors.menuInk),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.menuBorder),
            Expanded(child: _buildContents()),
            if (items.isNotEmpty) _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildContents() {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (errorMessage?.trim().isNotEmpty == true)
                  _buildError(errorMessage!),

                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 36),
                    child: Column(
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedShoppingBasket01,
                          size: 40,
                          color: AppColors.menuMuted,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Your cart is empty',
                          style: TextStyle(
                            color: AppColors.menuInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.builder(
            itemCount: items.length,

            itemBuilder: (context, index) {
              final item = items[index];
              return CartItemRowMolecule(
                item: item,
                onEdit: isSubmitting ? null : () => onEditItem(item),
                onIncrement: isSubmitting
                    ? null
                    : () => onUpdateQuantity(item.id, item.quantity + 1),
                onDecrement: isSubmitting
                    ? null
                    : () => onUpdateQuantity(item.id, item.quantity - 1),
              );
            },
          ),
        ),

        if (items.isNotEmpty && suggestions.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(color: AppColors.menuBorder),
                  const Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(20, 6, 20, 10),
                    child: Text(
                      'More from the menu',
                      style: TextStyle(
                        color: AppColors.menuInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final item in suggestions)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 10),
                            child: CartSuggestionMolecule(
                              item: item,
                              onAdd: isSubmitting || onAddSuggestion == null
                                  ? null
                                  : () => onAddSuggestion!(item),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildError(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              style: const TextStyle(color: Color(0xFFC62828)),
            ),
          ),
          if (onDismissError != null)
            IconButton(
              tooltip: 'Dismiss error',
              onPressed: onDismissError,
              icon: const HugeIcon(icon: HugeIcons.strokeRoundedCancel01),
            ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.menuSurface,
        border: Border(top: BorderSide(color: AppColors.menuBorder)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total Amount',
                    style: TextStyle(
                      color: AppColors.menuInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                PriceTagAtom(
                  price: totalAmount,
                  style: const TextStyle(
                    color: AppColors.menuInk,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: isSubmitting ? null : onSubmitOrder,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.menuAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: isSubmitting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Send to kitchen'),
            ),
          ],
        ),
      ),
    );
  }
}
