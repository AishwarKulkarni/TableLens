import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/cart_cubit.dart';
import '../../application/menu_cubit.dart';
import '../../application/order_cubit.dart';
import '../../application/table_session_cubit.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/table_order.dart';
import '../atoms/app_colors.dart';
import '../organisms/cart_overlay_organism.dart';
import '../organisms/dish_detail_modal_organism.dart';
import '../organisms/order_summary_modal_organism.dart';
import '../organisms/table_prompt_dialog_organism.dart';
import '../templates/responsive_menu_template.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final tenantId = context.read<TableSessionCubit>().state.tenantId;
    context.read<MenuCubit>().loadMenu(tenantId: tenantId);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _ensureTableOrPrompt(VoidCallback onValidTable) {
    final tableCubit = context.read<TableSessionCubit>();
    if (!tableCubit.state.hasTable) {
      _showTablePromptDialog(onSuccess: onValidTable);
    } else {
      onValidTable();
    }
  }

  void _showTablePromptDialog({VoidCallback? onSuccess}) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => TablePromptDialogOrganism(
        initialTable: context.read<TableSessionCubit>().state.tableNumber,
        onConfirm: (tableNumber) {
          context.read<TableSessionCubit>().setManualTable(tableNumber);
          context.read<CartCubit>().bindTable(tableNumber);
          context.read<OrderCubit>().loadOrderHistory(tableNumber);
          if (onSuccess != null) {
            onSuccess();
          }
        },
      ),
    );
  }

  void _onAddItem(MenuItem item) {
    _ensureTableOrPrompt(() {
      context.read<CartCubit>().addItem(item);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added ${item.name} to cart'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryDark,
          action: SnackBarAction(
            label: 'View Cart',
            textColor: Colors.white,
            onPressed: _openCart,
          ),
        ),
      );
    });
  }

  void _onInfoItem(MenuItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DishDetailModalOrganism(
        item: item,
        onAddToCart: (quantity, notes) {
          _ensureTableOrPrompt(() {
            final cartCubit = context.read<CartCubit>();
            for (var i = 0; i < quantity; i++) {
              cartCubit.addItem(item, specialInstructions: notes);
            }
          });
        },
      ),
    );
  }

  void _openCart() {
    _ensureTableOrPrompt(() {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (bottomSheetContext) => BlocBuilder<CartCubit, CartState>(
          builder: (context, cartState) {
            final orderState = context.watch<OrderCubit>().state;
            final tableSession = context.watch<TableSessionCubit>().state;

            return CartOverlayOrganism(
              items: cartState.items,
              tableNumber: tableSession.tableNumber,
              totalAmount: cartState.totalAmount,
              isSubmitting: orderState.isSubmitting,
              onUpdateQuantity: (id, qty) {
                context.read<CartCubit>().updateQuantity(id, qty);
              },
              onClearCart: () => context.read<CartCubit>().clearCart(),
              onClose: () => Navigator.of(bottomSheetContext).pop(),
              onSubmitOrder: () async {
                final navigator = Navigator.of(bottomSheetContext);
                final orderCubit = context.read<OrderCubit>();
                final cartCubit = context.read<CartCubit>();
                final order = await orderCubit.submitOrder(
                  tableSession.tableNumber,
                  cartState.items,
                );
                if (order != null && mounted) {
                  await cartCubit.clearCart();
                  navigator.pop();
                  _showOrderSummary(order);
                }
              },
            );
          },
        ),
      );
    });
  }

  void _showOrderSummary(TableOrder order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocBuilder<OrderCubit, OrderState>(
        builder: (context, orderState) {
          return OrderSummaryModalOrganism(
            latestOrder: orderState.latestOrder ?? order,
            orderHistory: orderState.orderHistory,
            onOrderMore: () => Navigator.of(context).pop(),
          );
        },
      ),
    );
  }

  void _onCallWaiter() {
    _ensureTableOrPrompt(() {
      final tableNumber = context.read<TableSessionCubit>().state.tableNumber;
      context.read<OrderCubit>().callWaiter(tableNumber);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Staff has been notified for Table $tableNumber'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TableSessionCubit, TableSessionState>(
          listenWhen: (previous, current) =>
              previous.tenantId != current.tenantId,
          listener: (context, sessionState) {
            context.read<MenuCubit>().loadMenu(tenantId: sessionState.tenantId);
          },
        ),
        BlocListener<OrderCubit, OrderState>(
          listener: (context, orderState) {
            if (orderState.notificationMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(orderState.notificationMessage!),
                  backgroundColor: AppColors.primary,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              context.read<OrderCubit>().dismissNotification();
            }
          },
        ),
      ],
      child: BlocBuilder<MenuCubit, MenuState>(
        builder: (context, menuState) {
          if (menuState.status == MenuStatus.loading ||
              menuState.status == MenuStatus.initial) {
            return const Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            );
          }

          if (menuState.status == MenuStatus.error) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(menuState.errorMessage ?? 'Failed to load menu'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        final tenantId =
                            context.read<TableSessionCubit>().state.tenantId;
                        context.read<MenuCubit>().loadMenu(tenantId: tenantId);
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

            final cartState = context.watch<CartCubit>().state;
            final tableState = context.watch<TableSessionCubit>().state;

            return ResponsiveMenuTemplate(
              profile: menuState.restaurant!,
              tableNumber: tableState.tableNumber,
              categories: menuState.categories,
              selectedCategoryId: menuState.selectedCategoryId,
              items: menuState.filteredItems,
              cartItemCount: cartState.totalItemCount,
              cartTotalAmount: cartState.totalAmount,
              searchController: _searchController,
              onSelectCategory: (categoryId) {
                context.read<MenuCubit>().selectCategory(categoryId);
              },
              onSearchChanged: (query) {
                context.read<MenuCubit>().updateSearchQuery(query);
              },
              onSearchClear: () {
                _searchController.clear();
                context.read<MenuCubit>().clearSearch();
              },
              onAddItem: _onAddItem,
              onInfoItem: _onInfoItem,
              onOpenCart: _openCart,
              onCallWaiter: _onCallWaiter,
              onEditTable: () => _showTablePromptDialog(),
            );
          },
        ),
      );
  }
}
