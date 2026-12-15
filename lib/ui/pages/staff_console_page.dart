import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/menu_cubit.dart';
import '../../application/staff_auth_cubit.dart';
import '../../application/staff_console_cubit.dart';
import '../../core/config/app_config.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../../domain/entities/staff_user.dart';
import '../atoms/app_colors.dart';
import '../organisms/kitchen_order_queue_organism.dart';
import '../organisms/service_request_feed_organism.dart';
import '../organisms/staff_console_navigation_organism.dart';
import '../organisms/staff_dashboard_organism.dart';
import '../organisms/staff_sign_in_organism.dart';
import '../organisms/table_qr_generator_organism.dart';
import '../templates/staff_auth_template.dart';
import '../templates/staff_console_template.dart';

class StaffConsolePage extends StatefulWidget {
  final String tenantId;
  final Future<void> Function(String htmlContent)? onPrintQrHtml;
  final Future<void> Function(String filename, String htmlContent)?
  onDownloadQrHtml;

  const StaffConsolePage({
    super.key,
    required this.tenantId,
    this.onPrintQrHtml,
    this.onDownloadQrHtml,
  });

  @override
  State<StaffConsolePage> createState() => _StaffConsolePageState();
}

class _StaffConsolePageState extends State<StaffConsolePage> {
  StaffConsoleSection _section = StaffConsoleSection.dashboard;
  bool _isRestoringSession = false;
  String? _watchingTenantId;

  void _selectSection(StaffConsoleSection section) {
    setState(() => _section = section);
  }

  @override
  void initState() {
    super.initState();
    final authCubit = context.read<StaffAuthCubit>();
    final menuCubit = context.read<MenuCubit>();

    if (menuCubit.state.status == MenuStatus.initial ||
        menuCubit.state.tenantId != widget.tenantId) {
      menuCubit.loadMenu(tenantId: widget.tenantId);
    }

    if (authCubit.state.isAuthenticated) {
      _startWatchingForUser(authCubit.state.staffUser!);
    } else if (authCubit.state.status == StaffAuthStatus.initial) {
      _isRestoringSession = true;
      authCubit.restoreSession(tenantId: widget.tenantId).whenComplete(() {
        if (mounted) {
          setState(() {
            _isRestoringSession = false;
          });
        }
      });
    }
  }

  void _startWatchingForUser(StaffUser user) {
    final effectiveTenant = user.tenantId.isNotEmpty
        ? user.tenantId
        : widget.tenantId;
    if (_watchingTenantId == effectiveTenant) return;
    _watchingTenantId = effectiveTenant;
    context.read<StaffConsoleCubit>().startWatching(tenantId: effectiveTenant);
  }

  RestaurantProfile _fallbackProfile() {
    final name = widget.tenantId == AppConfig.defaultTenantId
        ? 'Saffron & Spice'
        : widget.tenantId;
    return RestaurantProfile(
      id: widget.tenantId,
      name: name,
      location: '',
      logoUrl: '',
      heroImageUrl: '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<StaffAuthCubit, StaffAuthState>(
          listener: (context, authState) {
            if (_isRestoringSession &&
                authState.status != StaffAuthStatus.loading) {
              setState(() {
                _isRestoringSession = false;
              });
            }
            if (authState.isAuthenticated) {
              _startWatchingForUser(authState.staffUser!);
            } else if (authState.status == StaffAuthStatus.unauthenticated) {
              _watchingTenantId = null;
              _section = StaffConsoleSection.dashboard;
            }
          },
        ),
        BlocListener<StaffConsoleCubit, StaffConsoleState>(
          listenWhen: (prev, curr) =>
              prev.notificationMessage != curr.notificationMessage &&
              curr.notificationMessage != null,
          listener: (context, consoleState) {
            final message = consoleState.notificationMessage;
            if (message != null) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(message),
                  backgroundColor: AppColors.menuAccent,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              context.read<StaffConsoleCubit>().dismissNotification();
            }
          },
        ),
      ],
      child: BlocBuilder<StaffAuthCubit, StaffAuthState>(
        builder: (context, authState) {
          final menuState = context.watch<MenuCubit>().state;
          final profile = menuState.restaurant;

          if (_isRestoringSession ||
              authState.status == StaffAuthStatus.initial) {
            return const Scaffold(
              backgroundColor: AppColors.menuCanvas,
              body: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.menuAccent,
                  ),
                ),
              ),
            );
          }

          if (!authState.isAuthenticated) {
            return Scaffold(
              backgroundColor: AppColors.menuSurface,
              body: StaffAuthTemplate(
                child: StaffSignInOrganism(
                  profile: profile,
                  isLoading: authState.status == StaffAuthStatus.loading,
                  errorMessage: authState.errorMessage,
                  onClearError: () => context.read<StaffAuthCubit>().clearError(),
                  onSignUp: (email, password) => context
                      .read<StaffAuthCubit>()
                      .signUp(email: email, password: password),
                  onSignIn: (email, password) {
                    context.read<StaffAuthCubit>().signIn(
                      email: email,
                      password: password,
                      tenantId: widget.tenantId,
                    );
                  },
                ),
              ),
            );
          }

          final staffUser = authState.staffUser!;
          final consoleState = context.watch<StaffConsoleCubit>().state;
          final effectiveProfile = profile ?? _fallbackProfile();
          final effectiveSlug = staffUser.tenantSlug.isNotEmpty
              ? staffUser.tenantSlug
              : (widget.tenantId.isNotEmpty
                    ? widget.tenantId
                    : AppConfig.defaultTenantId);
          final watchingTenant =
              _watchingTenantId ??
              (staffUser.tenantId.isNotEmpty
                  ? staffUser.tenantId
                  : widget.tenantId);

          final body = switch (_section) {
            StaffConsoleSection.dashboard => StaffDashboardOrganism(
              activeOrders: consoleState.activeOrders,
              pendingRequestCount: consoleState.pendingServiceRequestCount,
              isLoading: consoleState.isLoading,
              errorMessage: consoleState.errorMessage,
              onRetry: () => context.read<StaffConsoleCubit>().startWatching(
                tenantId: watchingTenant,
              ),
              onOpenKitchen: () =>
                  _selectSection(StaffConsoleSection.kitchenQueue),
              onOpenRequests: () =>
                  _selectSection(StaffConsoleSection.serviceRequests),
              onOpenQrCodes: () => _selectSection(StaffConsoleSection.qrCodes),
            ),
            StaffConsoleSection.kitchenQueue => KitchenOrderQueueOrganism(
              ordersGroupedByTable: consoleState.ordersGroupedByTable,
              billRequestsByTable: consoleState.billRequestsByTable,
              tablesReadyToSettle: consoleState.tablesReadyToSettle,
              busyOrderIds: consoleState.busyOrderIds,
              busySettlementTables: consoleState.busySettlementTables,
              isLoading: consoleState.isLoading,
              errorMessage: consoleState.errorMessage,
              onAdvanceOrder: (order) =>
                  context.read<StaffConsoleCubit>().advanceOrderStatus(order),
              onSettleTable: (tableNumber) =>
                  context.read<StaffConsoleCubit>().settleTable(
                    tableNumber: tableNumber,
                    tenantId: watchingTenant,
                  ),
              onRetry: () => context.read<StaffConsoleCubit>().startWatching(
                tenantId: watchingTenant,
              ),
              onDismissError: () =>
                  context.read<StaffConsoleCubit>().dismissError(),
            ),
            StaffConsoleSection.serviceRequests => ServiceRequestFeedOrganism(
              requests: consoleState.activeServiceRequests,
              tablesReadyToSettle: consoleState.tablesReadyToSettle,
              busyRequestIds: consoleState.busyRequestIds,
              busySettlementTables: consoleState.busySettlementTables,
              isLoading: consoleState.isLoading,
              errorMessage: consoleState.errorMessage,
              onAcknowledge: (id) =>
                  context.read<StaffConsoleCubit>().acknowledgeRequest(id),
              onComplete: (id) =>
                  context.read<StaffConsoleCubit>().completeRequest(id),
              onSettleTable: (tableNumber, billRequestId) =>
                  context.read<StaffConsoleCubit>().settleTable(
                    tableNumber: tableNumber,
                    billRequestId: billRequestId,
                    tenantId: watchingTenant,
                  ),
              onRetry: () => context.read<StaffConsoleCubit>().startWatching(
                tenantId: watchingTenant,
              ),
              onDismissError: () =>
                  context.read<StaffConsoleCubit>().dismissError(),
            ),
            StaffConsoleSection.qrCodes => TableQrGeneratorOrganism(
              profile: effectiveProfile,
              tenantSlug: effectiveSlug,
              onPrintHtml: widget.onPrintQrHtml,
              onDownloadHtml: widget.onDownloadQrHtml,
            ),
          };

          return StaffConsoleTemplate(
            profile: profile,
            staffUser: staffUser,
            activeSection: _section,
            pendingServiceRequestCount: consoleState.pendingServiceRequestCount,
            onSelectSection: _selectSection,
            onSignOut: () => context.read<StaffAuthCubit>().signOut(),
            body: body,
          );
        },
      ),
    );
  }
}
