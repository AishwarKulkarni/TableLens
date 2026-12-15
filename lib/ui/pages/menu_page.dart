import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/cart_cubit.dart';
import '../../application/menu_cubit.dart';
import '../../application/order_cubit.dart';
import '../../application/table_session_cubit.dart';
import '../../core/config/app_config.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/dish_modifier.dart';
import '../../domain/entities/table_order.dart';
import '../atoms/app_colors.dart';
import '../organisms/cart_overlay_organism.dart';
import '../organisms/dish_detail_modal_organism.dart';
import '../organisms/order_summary_modal_organism.dart';
import '../organisms/service_request_modal_organism.dart';
import '../organisms/table_prompt_dialog_organism.dart';
import '../templates/menu_bottom_sheet.dart';
import '../templates/responsive_menu_template.dart';
import 'menu_search_page.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  bool _isCartOpen = false;
  bool _isMenuOpen = false;
  bool _isServiceModalOpen = false;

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

  void _ensureTableOrPrompt(VoidCallback onValidTable) {
    final tableCubit = context.read<TableSessionCubit>();
    if (!tableCubit.state.hasTable) {
      _showTablePromptDialog(onSuccess: onValidTable);
    } else {
      onValidTable();
    }
  }

  Future<void> _showTablePromptDialog({VoidCallback? onSuccess}) async {
    final tableSessionCubit = context.read<TableSessionCubit>();
    final session = tableSessionCubit.state;
    final menu = context.read<MenuCubit>().state;
    final labels = menu.tenantId == session.tenantId
        ? menu.restaurant?.tableLabels ?? const <String>[]
        : const <String>[];

    final tableNumber = await showMenuBottomSheet<String>(
      context: context,
      builder: (_) => TablePromptDialogOrganism(
        initialTable: session.tableNumber,
        tableLabels: labels.isNotEmpty
            ? labels
            : [
                for (
                  var number = AppConfig.defaultFirstTable;
                  number <= AppConfig.defaultLastTable;
                  number++
                )
                  '$number',
              ],
      ),
    );
    if (!mounted ||
        tableNumber == null ||
        tableNumber == session.tableNumber ||
        tableSessionCubit.state.tenantId != session.tenantId)
      return;

    final cartCubit = context.read<CartCubit>();
    await tableSessionCubit.setManualTable(tableNumber);
    await cartCubit.bindTable(tableNumber);
    if (mounted) onSuccess?.call();
  }

  Future<bool> _confirmAction(
    String title,
    String message,
    String action,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _onAddItem(MenuItem item) {
    final modifiers = <SelectedModifier>[];
    for (final group in item.modifierGroups) {
      final options = group.quickAddOptions;
      if (options.length < group.requiredSelectionCount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.name} is currently unavailable.')),
        );
        return;
      }
      for (final option in options) {
        modifiers.add(
          SelectedModifier(
            groupId: group.id,
            groupName: group.name,
            optionId: option.id,
            optionName: option.name,
            priceDelta: option.priceDelta,
          ),
        );
      }
    }
    _addToCart(item, modifiers);
  }

  void _addToCart(MenuItem item, List<SelectedModifier> modifiers) {
    _ensureTableOrPrompt(() {
      context.read<CartCubit>().addItem(
        item,
        selectedModifiers: modifiers,
      );
      if (_isCartOpen) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added ${item.name} to cart'),
          duration: const Duration(seconds: 2),
          persist: false,
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.menuInk,
          action: SnackBarAction(
            label: 'View Cart',
            textColor: Colors.white,
            onPressed: _openCart,
          ),
        ),
      );
    });
  }

  void _editCartItem(BuildContext cartContext, CartItem cartItem) {
    final cart = context.read<CartCubit>();
    final table = cart.state.tableNumber;
    showMenuBottomSheet<void>(
      context: cartContext,
      builder: (_) => DishDetailModalOrganism(
        item: cartItem.item,
        cartItem: cartItem,
        onAddToCartWithModifiers: (quantity, notes, selectedModifiers) {
          if (!mounted || cart.state.tableNumber != table) return;
          context.read<OrderCubit>().dismissError();
          cart.updateItem(
            cartItem.id,
            quantity: quantity,
            specialInstructions: notes,
            selectedModifiers: selectedModifiers,
          );
        },
      ),
    );
  }

  Future<void> _openMenu() async {
    final menu = context.read<MenuCubit>();
    final tenantId = menu.state.tenantId;
    _isMenuOpen = true;
    menu.clearSearch();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MenuSearchPage(
          tenantId: tenantId,
          onAdd: _onAddItem,
        ),
      ),
    );
    _isMenuOpen = false;
    if (mounted) menu.clearSearch();
  }

  void _openCart() {
    _ensureTableOrPrompt(() {
      _isCartOpen = true;
      context.read<OrderCubit>().dismissError();
      showMenuBottomSheet(
        context: context,
        maxHeightFactor: 0.7,
        builder: (bottomSheetContext) => BlocBuilder<CartCubit, CartState>(
          builder: (context, cartState) {
            final orderState = context.watch<OrderCubit>().state;
            final tableSession = context.watch<TableSessionCubit>().state;
            final menu = context.watch<MenuCubit>().state;
            final itemIds = cartState.items.map((line) => line.item.id).toSet();
            final suggestions = menu.tenantId == tableSession.tenantId
                ? menu.allItems.where((item) {
                    return item.isAvailable &&
                        !itemIds.contains(item.id) &&
                        item.modifierGroups.every(
                          (group) => group.quickAddOptions.length >=
                              group.requiredSelectionCount,
                        );
                  }).take(6).toList()
                : const <MenuItem>[];

            return CartOverlayOrganism(
              items: cartState.items,
              suggestions: suggestions,
              onAddSuggestion: _onAddItem,
              onBrowseMenu: () {
                Navigator.of(bottomSheetContext).pop();
                if (!_isMenuOpen) _openMenu();
              },
              tableNumber: tableSession.tableNumber,
              totalAmount: cartState.totalAmount,
              isSubmitting: orderState.isSubmitting,
              errorMessage: orderState.errorMessage,
              onDismissError: () => context.read<OrderCubit>().dismissError(),
              onUpdateQuantity: (id, qty) {
                if (orderState.isSubmitting) return;
                context.read<OrderCubit>().dismissError();
                context.read<CartCubit>().updateQuantity(id, qty);
              },
              onEditItem: (item) => _editCartItem(bottomSheetContext, item),
              onClearCart: () async {
                final confirmed = await _confirmAction(
                  'Clear your Cart?',
                  'This removes every dish you haven’t sent to the kitchen.',
                  'Clear Cart',
                );
                if (!confirmed || !context.mounted) return;
                context.read<OrderCubit>().dismissError();
                context.read<CartCubit>().clearCart();
              },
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
                  if (bottomSheetContext.mounted) navigator.pop();
                  if (mounted) _showOrderSummary(order);
                }
              },
            );
          },
        ),
      ).whenComplete(() {
        _isCartOpen = false;
        if (mounted) {
          context.read<OrderCubit>().dismissError();
        }
      });
    });
  }

  void _showOrderSummary([TableOrder? order]) {
    showMenuBottomSheet(
      context: context,
      builder: (summaryContext) => BlocBuilder<OrderCubit, OrderState>(
        builder: (context, orderState) {
          final latest =
              orderState.orderHistory.lastOrNull ??
              orderState.latestOrder ??
              order;
          if (latest == null) {
            return Material(
              color: AppColors.menuSurface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: orderState.ordersOutOfSync
                      ? MaterialBanner(
                          content: const Text('Couldn’t load orders.'),
                          actions: [
                            TextButton(
                              onPressed: context
                                  .read<OrderCubit>()
                                  .refreshSession,
                              child: const Text('Retry'),
                            ),
                          ],
                        )
                      : const Text(
                          'No table orders yet. Orders appear here after they are sent to the kitchen.',
                        ),
                ),
              ),
            );
          }
          return OrderSummaryModalOrganism(
            latestOrder: latest,
            orderHistory: orderState.orderHistory,
            onRetrySync: orderState.ordersOutOfSync
                ? context.read<OrderCubit>().refreshSession
                : null,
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
      _isServiceModalOpen = true;
      final sessionState = context.read<TableSessionCubit>().state;
      showMenuBottomSheet(
        context: context,
        builder: (modalContext) => BlocBuilder<OrderCubit, OrderState>(
          builder: (context, orderState) {
            return ServiceRequestModalOrganism(
              tableNumber: sessionState.tableNumber,
              initialRequestBill: initialRequestBill,
              activeRequests: orderState.activeServiceRequests,
              isSubmitting: orderState.isSendingServiceRequest,
              errorMessage: orderState.errorMessage,
              onRetrySync: orderState.requestsOutOfSync
                  ? context.read<OrderCubit>().refreshSession
                  : null,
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
      ).whenComplete(() {
        _isServiceModalOpen = false;
        if (mounted) {
          context.read<OrderCubit>().dismissError();
        }
      });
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
            if (context.read<MenuCubit>().state.tenantId !=
                sessionState.tenantId) {
              context.read<MenuCubit>().loadMenu(
                tenantId: sessionState.tenantId,
              );
            }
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
            if (orderState.errorMessage != null &&
                !_isCartOpen &&
                !_isServiceModalOpen) {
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
          final hasCurrentMenu =
              menuState.restaurant != null &&
              menuState.tenantId ==
                  context.watch<TableSessionCubit>().state.tenantId;
          if (!hasCurrentMenu &&
              (menuState.status == MenuStatus.loading ||
                  menuState.status == MenuStatus.initial)) {
            return const Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            );
          }

          if (!hasCurrentMenu) {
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
                          const HugeIcon(
                            icon: HugeIcons.strokeRoundedCloudOff,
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
                            menuState.errorMessage ?? 'Please check your internet connection and try again.',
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
                              context.read<MenuCubit>().loadMenu(
                                tenantId: tenantId,
                              );
                            },
                            icon: const HugeIcon(
                              icon: HugeIcons.strokeRoundedRefresh,
                              size: 18,
                            ),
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
            items: [for (final section in menuState.sections) ...section.items],
            cartItemCount: cartState.totalItemCount,
            onAddItem: _onAddItem,
            onOpenMenu: _openMenu,
            onOpenCart: _openCart,
            onOpenOrders: _showOrderSummary,
            onCallWaiter: _onCallWaiter,
            onEditTable: _showTablePromptDialog,
            onRetry: () => context.read<MenuCubit>().loadMenu(
              tenantId: tableState.tenantId,
            ),
            hasRefreshError: menuState.status == MenuStatus.error,
          );
        },
      ),
    );
  }
}
