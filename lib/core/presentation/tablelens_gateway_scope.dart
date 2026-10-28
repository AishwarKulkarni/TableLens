import 'package:flutter/widgets.dart';
import '../gateway/tablelens_gateway.dart';

/// InheritedWidget providing access to [TableLensGateway] throughout the widget hierarchy.
class TableLensGatewayScope extends InheritedWidget {
  final TableLensGateway gateway;

  const TableLensGatewayScope({
    super.key,
    required this.gateway,
    required super.child,
  });

  static TableLensGateway of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TableLensGatewayScope>();
    assert(scope != null, 'No TableLensGatewayScope found in context');
    return scope!.gateway;
  }

  static TableLensGateway? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TableLensGatewayScope>();
    return scope?.gateway;
  }

  @override
  bool updateShouldNotify(TableLensGatewayScope oldWidget) => gateway != oldWidget.gateway;
}

