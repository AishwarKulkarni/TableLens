import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cart_repository.dart';
import '../fixtures/kitchen14_fixture.dart';
import '../fixtures/sakura_bistro_fixture.dart';

class LocalStorageCartRepository implements CartRepository {
  final Map<String, List<CartItem>> _memoryFallback = {};

  String _getKey(String tableNumber) => 'table_lens_cart_$tableNumber';

  @override
  Future<List<CartItem>> loadCart(String tableNumber) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_getKey(tableNumber));
      if (jsonString == null || jsonString.isEmpty) {
        return _memoryFallback[tableNumber] ?? [];
      }

      final List<dynamic> decoded = jsonDecode(jsonString);
      final List<CartItem> items = [];

      for (final raw in decoded) {
        final map = raw as Map<String, dynamic>;
        final itemId = map['itemId'] as String;
        final allFixtureItems = [
          ...Kitchen14Fixture.menuItems,
          ...SakuraBistroFixture.menuItems,
        ];
        final matchingItem = allFixtureItems.cast<dynamic>().firstWhere(
              (item) => item.id == itemId,
              orElse: () => null,
            );

        if (matchingItem != null) {
          items.add(
            CartItem(
              id: map['id'] as String,
              item: matchingItem,
              quantity: map['quantity'] as int,
              specialInstructions: map['specialInstructions'] as String?,
            ),
          );
        }
      }

      _memoryFallback[tableNumber] = items;
      return items;
    } catch (_) {
      return _memoryFallback[tableNumber] ?? [];
    }
  }

  @override
  Future<void> saveCart(String tableNumber, List<CartItem> items) async {
    _memoryFallback[tableNumber] = List.from(items);
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = items
          .map((ci) => {
                'id': ci.id,
                'itemId': ci.item.id,
                'quantity': ci.quantity,
                'specialInstructions': ci.specialInstructions,
              })
          .toList();
      await prefs.setString(_getKey(tableNumber), jsonEncode(data));
    } catch (_) {}
  }

  @override
  Future<void> clearCart(String tableNumber) async {
    _memoryFallback.remove(tableNumber);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_getKey(tableNumber));
    } catch (_) {}
  }
}

