import 'package:flutter/material.dart';
import 'core/gateway/fake_tablelens_gateway.dart';
import 'core/presentation/tablelens_app.dart';
import 'core/router/url_strategy_setup.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();

  final gateway = FakeTableLensGateway();

  runApp(TableLensApp(gateway: gateway));
}
