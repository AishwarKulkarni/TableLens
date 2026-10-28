import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../domain/models/venue.dart';
import '../../../gateway/tablelens_gateway.dart';
import '../../tablelens_gateway_scope.dart';

/// Persistent shell layout for Admin Panel (/admin/*) with desktop sidebar and bottom nav bar.
class AdminShellScaffold extends StatefulWidget {
  final Widget child;
  final AuthVenueService? authService;

  const AdminShellScaffold({
    super.key,
    required this.child,
    this.authService,
  });

  @override
  State<AdminShellScaffold> createState() => _AdminShellScaffoldState();
}

class _AdminShellScaffoldState extends State<AdminShellScaffold> {
  Venue? _venue;
  StreamSubscription? _authSub;

  @override
  void initState() {
    super.initState();
    _loadVenue();
  }

  @override
  void didUpdateWidget(covariant AdminShellScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.authService != oldWidget.authService) {
      _loadVenue();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  AuthVenueService? _resolveAuthService() {
    if (widget.authService != null) return widget.authService;
    return TableLensGatewayScope.maybeOf(context)?.authService;
  }

  Future<void> _loadVenue() async {
    final authService = _resolveAuthService();
    if (authService == null) return;

    final venue = await authService.getCurrentVenue();
    if (mounted) {
      setState(() {
        _venue = venue;
      });
    }

    _authSub?.cancel();
    _authSub = authService.authStateChanges.listen((_) async {
      final updatedVenue = await authService.getCurrentVenue();
      if (mounted) {
        setState(() {
          _venue = updatedVenue;
        });
      }
    });
  }

  int _calculateSelectedIndex(BuildContext context) {
    try {
      final location = GoRouterState.of(context).uri.path;
      if (location.startsWith('/admin/menu')) return 1;
      if (location.startsWith('/admin/tables')) return 2;
      if (location.startsWith('/admin/orders')) return 3;
      if (location.startsWith('/admin/settings')) return 4;
    } catch (_) {
      // When rendered outside a GoRouter tree (e.g. isolated component test)
    }
    return 0; // /admin or /admin/dashboard
  }

  void _onItemTapped(int index, BuildContext context) {
    try {
      switch (index) {
        case 0:
          context.go('/admin');
          break;
        case 1:
          context.go('/admin/menu');
          break;
        case 2:
          context.go('/admin/tables');
          break;
        case 3:
          context.go('/admin/orders');
          break;
        case 4:
          context.go('/admin/settings');
          break;
      }
    } catch (_) {}
  }

  Future<void> _handleSignOut() async {
    final authService = _resolveAuthService();
    if (authService != null) {
      await authService.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _calculateSelectedIndex(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront, size: 20),
            const SizedBox(width: 8),
            const Text('TableLens Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            if (_venue != null) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _venue!.name,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Kitchen Dashboard',
            icon: const Icon(Icons.restaurant),
            onPressed: () => context.go('/kitchen'),
          ),
          IconButton(
            key: const ValueKey('admin_logout_btn'),
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: _handleSignOut,
          ),
        ],
      ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: (idx) => _onItemTapped(idx, context),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu),
                label: Text('Menu'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.table_restaurant_outlined),
                selectedIcon: Icon(Icons.table_restaurant),
                label: Text('Tables'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: Text('Orders'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: Text('Settings'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: widget.child),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (idx) => _onItemTapped(idx, context),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu), label: 'Menu'),
          BottomNavigationBarItem(icon: Icon(Icons.table_restaurant), label: 'Tables'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
