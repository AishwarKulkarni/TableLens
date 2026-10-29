import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/features/ar_viewer/services/order_storage_adapter.dart';

void main() {
  group('Seam 1: OrderStorageAdapter Tests', () {
    late OrderStorageAdapter adapter;

    setUp(() {
      adapter = MemoryOrderStorageAdapter();
    });

    test('buildKey formats key as {venue_id}_{table_number}', () {
      final key = OrderStorageAdapter.formatKey(venueId: 'v-bistro', tableNumber: 5);
      expect(key, 'v-bistro_5');
    });

    test('saves and retrieves order token under {venue_id}_{table_number}', () async {
      await adapter.saveOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        orderId: 'ord-uuid-123',
      );

      final token = await adapter.getOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
      );

      expect(token, 'ord-uuid-123');
    });

    test('returns null when no token cached for table', () async {
      final token = await adapter.getOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 99,
      );

      expect(token, isNull);
    });

    test('isolates tokens across different tables and venues', () async {
      await adapter.saveOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        orderId: 'ord-table-1',
      );
      await adapter.saveOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 2,
        orderId: 'ord-table-2',
      );
      await adapter.saveOrderToken(
        venueId: 'v-other-venue',
        tableNumber: 1,
        orderId: 'ord-other-1',
      );

      expect(
        await adapter.getOrderToken(venueId: 'v-demo-kitchen', tableNumber: 1),
        'ord-table-1',
      );
      expect(
        await adapter.getOrderToken(venueId: 'v-demo-kitchen', tableNumber: 2),
        'ord-table-2',
      );
      expect(
        await adapter.getOrderToken(venueId: 'v-other-venue', tableNumber: 1),
        'ord-other-1',
      );
    });

    test('clearOrderToken removes cached token', () async {
      await adapter.saveOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
        orderId: 'ord-uuid-123',
      );

      await adapter.clearOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
      );

      final token = await adapter.getOrderToken(
        venueId: 'v-demo-kitchen',
        tableNumber: 1,
      );

      expect(token, isNull);
    });
  });
}
