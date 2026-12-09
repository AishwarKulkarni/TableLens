import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/core/config/app_config.dart';

void main() {
  group('AppConfig Tests', () {
    test('configures saffron-spice as the single default tenant without mock flags', () {
      expect(AppConfig.defaultTenantId, equals('saffron-spice'));
      expect(AppConfig.supabaseUrl, isEmpty);
      expect(AppConfig.supabaseAnonKey, isEmpty);
      expect(AppConfig.isSupabaseConfigured, isFalse);
    });
  });
}
