import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/dish_modifier.dart';
import '../../domain/repositories/cart_repository.dart';
import '../dtos/dish_modifier_dto.dart';
import '../dtos/menu_item_dto.dart';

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
        final rawItem = map['item'] as Map<String, dynamic>?;
        if (rawItem == null) continue;

        final menuItem = MenuItemDto.fromJson(rawItem).toDomain();
        final rawModifiers = map['selectedModifiers'] as List<dynamic>?;
        final selectedModifiers = rawModifiers == null
            ? const <SelectedModifier>[]
            : rawModifiers
                .map(
                  (m) => SelectedModifierDto.fromJson(
                    Map<String, dynamic>.from(m as Map),
                  ).toDomain(),
                )
                .toList();

        items.add(
          CartItem(
            id: map['id'] as String,
            item: menuItem,
            quantity: (map['quantity'] as num).toInt(),
            specialInstructions: map['specialInstructions'] as String?,
            selectedModifiers: selectedModifiers,
          ),
        );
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
      final data = items.map((ci) {
        final map = <String, dynamic>{
          'id': ci.id,
          'item': MenuItemDto.fromDomain(ci.item).toJson(),
          'quantity': ci.quantity,
          'specialInstructions': ci.specialInstructions,
        };
        if (ci.selectedModifiers.isNotEmpty) {
          map['selectedModifiers'] = ci.selectedModifiers
              .map((m) => SelectedModifierDto.fromDomain(m).toJson())
              .toList();
        }
        return map;
      }).toList();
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
