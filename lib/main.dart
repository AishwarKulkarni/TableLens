import 'package:ar_menu/core/gateway/tablelens_gateway.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/gateway/fake_tablelens_gateway.dart';
import 'core/gateway/supabase_tablelens_gateway.dart';
import 'core/presentation/tablelens_app.dart';
import 'core/router/url_strategy_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );
  // If credentials are provided, connect to Supabase; otherwise fall back to Fake Gateway
  final gateway = (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty)
      ? await _createSupabaseGateway(supabaseUrl, supabaseAnonKey)
      : FakeTableLensGateway();
  runApp(TableLensApp(gateway: gateway));
}

Future<TableLensGateway> _createSupabaseGateway(
    String url, String anonKey) async {
  await Supabase.initialize(
    url: url,
    publishableKey: anonKey,
  );
  return SupabaseTableLensGateway(client: Supabase.instance.client);
}
