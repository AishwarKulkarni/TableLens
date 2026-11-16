import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/core/config/app_config.dart';

void main() {
  group('AppConfig Tests', () {
    test('provides sensible defaults for mock execution', () {
      expect(AppConfig.useMockData, isTrue);
      expect(AppConfig.defaultTenantId, equals('kitchen-14'));
      expect(AppConfig.isSupabaseConfigured, isFalse);
    });
  });
}
