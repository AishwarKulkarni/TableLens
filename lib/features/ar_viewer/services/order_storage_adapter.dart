import 'order_storage_adapter_stub.dart'
    if (dart.library.html) 'order_storage_adapter_web.dart';

/// Contract for persisting customer order tokens in local storage.
///
/// Keys are canonically formatted as `{venue_id}_{table_number}`
/// per TableLens platform specification.
abstract class OrderStorageAdapter {
  static String formatKey({required String venueId, required int tableNumber}) {
    return '${venueId}_$tableNumber';
  }

  Future<void> saveOrderToken({
    required String venueId,
    required int tableNumber,
    required String orderId,
  });

  Future<String?> getOrderToken({
    required String venueId,
    required int tableNumber,
  });

  Future<void> clearOrderToken({
    required String venueId,
    required int tableNumber,
  });

  factory OrderStorageAdapter.defaultAdapter() => createDefaultStorageAdapter();
}

/// In-memory implementation of [OrderStorageAdapter] for testing and non-web environments.
class MemoryOrderStorageAdapter implements OrderStorageAdapter {
  final Map<String, String> _storage = {};

  MemoryOrderStorageAdapter([Map<String, String>? initialStorage]) {
    if (initialStorage != null) {
      _storage.addAll(initialStorage);
    }
  }

  @override
  Future<void> saveOrderToken({
    required String venueId,
    required int tableNumber,
    required String orderId,
  }) async {
    final key = OrderStorageAdapter.formatKey(venueId: venueId, tableNumber: tableNumber);
    _storage[key] = orderId;
  }

  @override
  Future<String?> getOrderToken({
    required String venueId,
    required int tableNumber,
  }) async {
    final key = OrderStorageAdapter.formatKey(venueId: venueId, tableNumber: tableNumber);
    return _storage[key];
  }

  @override
  Future<void> clearOrderToken({
    required String venueId,
    required int tableNumber,
  }) async {
    final key = OrderStorageAdapter.formatKey(venueId: venueId, tableNumber: tableNumber);
    _storage.remove(key);
  }
}
