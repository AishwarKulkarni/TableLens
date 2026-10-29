import 'package:web/web.dart' as web;
import 'order_storage_adapter.dart';

class WebOrderStorageAdapter implements OrderStorageAdapter {
  const WebOrderStorageAdapter();

  @override
  Future<void> saveOrderToken({
    required String venueId,
    required int tableNumber,
    required String orderId,
  }) async {
    final key = OrderStorageAdapter.formatKey(venueId: venueId, tableNumber: tableNumber);
    web.window.localStorage.setItem(key, orderId);
  }

  @override
  Future<String?> getOrderToken({
    required String venueId,
    required int tableNumber,
  }) async {
    final key = OrderStorageAdapter.formatKey(venueId: venueId, tableNumber: tableNumber);
    return web.window.localStorage.getItem(key);
  }

  @override
  Future<void> clearOrderToken({
    required String venueId,
    required int tableNumber,
  }) async {
    final key = OrderStorageAdapter.formatKey(venueId: venueId, tableNumber: tableNumber);
    web.window.localStorage.removeItem(key);
  }
}

OrderStorageAdapter createDefaultStorageAdapter() => const WebOrderStorageAdapter();
