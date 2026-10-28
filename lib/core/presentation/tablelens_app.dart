import 'package:flutter/material.dart';
import '../gateway/tablelens_gateway.dart';
import '../router/tablelens_router.dart';
import 'tablelens_gateway_scope.dart';

/// Root application widget for TableLens.
class TableLensApp extends StatefulWidget {
  final TableLensGateway gateway;
  final String? initialLocation;

  const TableLensApp({
    super.key,
    required this.gateway,
    this.initialLocation,
  });

  @override
  State<TableLensApp> createState() => _TableLensAppState();
}

class _TableLensAppState extends State<TableLensApp> {
  late final router = TableLensRouter.createRouter(
    gateway: widget.gateway,
    initialLocation: widget.initialLocation,
  );

  @override
  Widget build(BuildContext context) {
    return TableLensGatewayScope(
      gateway: widget.gateway,
      child: MaterialApp.router(
        title: 'TableLens',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF5722), // TableLens Warm Coral
          ),
          useMaterial3: true,
        ),
        routerConfig: router,
      ),
    );
  }
}

