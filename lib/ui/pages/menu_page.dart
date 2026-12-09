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
import '../organisms/service_request_modal_organism.dart';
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
    final sessionState = context.read<TableSessionCubit>().state;
    context.read<MenuCubit>().loadMenu(tenantId: sessionState.tenantId);
    if (sessionState.tableNumber.isNotEmpty) {
      context.read<OrderCubit>().bindSession(
            tableNumber: sessionState.tableNumber,
            tenantId: sessionState.tenantId,
          );
    }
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
          final sessionState = context.read<TableSessionCubit>().state;
          context.read<TableSessionCubit>().setManualTable(tableNumber);
          context.read<CartCubit>().bindTable(tableNumber);
          context.read<OrderCubit>().bindSession(
                tableNumber: tableNumber,
                tenantId: sessionState.tenantId,
              );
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
                  tenantId: tableSession.tenantId,
                  tableNumber: tableSession.tableNumber,
                  items: cartState.items,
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
      builder: (summaryContext) => BlocBuilder<OrderCubit, OrderState>(
        builder: (context, orderState) {
          return OrderSummaryModalOrganism(
            latestOrder: orderState.latestOrder ?? order,
            orderHistory: orderState.orderHistory,
            onOrderMore: () => Navigator.of(summaryContext).pop(),
            onRequestBill: () {
              Navigator.of(summaryContext).pop();
              _openServiceRequestModal(initialRequestBill: true);
            },
          );
        },
      ),
    );
  }

  void _onCallWaiter() {
    _openServiceRequestModal();
  }

  void _openServiceRequestModal({bool initialRequestBill = false}) {
    _ensureTableOrPrompt(() {
      final sessionState = context.read<TableSessionCubit>().state;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (modalContext) => BlocBuilder<OrderCubit, OrderState>(
          builder: (context, orderState) {
            return ServiceRequestModalOrganism(
              tableNumber: sessionState.tableNumber,
              initialRequestBill: initialRequestBill,
              activeRequests: orderState.activeServiceRequests,
              isSubmitting: orderState.isSendingServiceRequest,
              errorMessage: orderState.errorMessage,
              onCallWaiter: (_) {},
              onRequestBill: () {},
              onCallWaiterAsync: (reason) async {
                final req = await context.read<OrderCubit>().callWaiter(
                      sessionState.tableNumber,
                      tenantId: sessionState.tenantId,
                      reason: reason,
                    );
                return req != null;
              },
              onRequestBillAsync: () async {
                final req = await context.read<OrderCubit>().requestCheck(
                      sessionState.tableNumber,
                      tenantId: sessionState.tenantId,
                    );
                return req != null;
              },
              onCancelRequest: (requestId) {
                context.read<OrderCubit>().cancelServiceRequest(requestId);
              },
              onClose: () => Navigator.of(modalContext).pop(),
            );
          },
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
              previous.tenantId != current.tenantId ||
              previous.tableNumber != current.tableNumber,
          listener: (context, sessionState) {
            context.read<MenuCubit>().loadMenu(tenantId: sessionState.tenantId);
            if (sessionState.tableNumber.isNotEmpty) {
              context.read<OrderCubit>().bindSession(
                    tableNumber: sessionState.tableNumber,
                    tenantId: sessionState.tenantId,
                  );
            }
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
            if (orderState.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(orderState.errorMessage!),
                  backgroundColor: const Color(0xFFC62828),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              context.read<OrderCubit>().dismissError();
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
              backgroundColor: AppColors.background,
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 48,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Unable to Load Menu',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            menuState.errorMessage ??
                                'Please check your internet connection and try again.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () {
                              final tenantId = context
                                  .read<TableSessionCubit>()
                                  .state
                                  .tenantId;
                              context
                                  .read<MenuCubit>()
                                  .loadMenu(tenantId: tenantId);
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
