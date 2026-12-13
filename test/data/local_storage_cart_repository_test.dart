import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/data/repositories/local_storage_cart_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/dish_modifier.dart';
import 'package:table_lens/domain/entities/menu_item.dart';

void main() {
  const butterChicken = MenuItem(
    id: 'dish-butter-chicken',
    categoryId: 'c-special',
    name: 'Old Delhi Butter Chicken',
    description: 'Char-grilled tandoori chicken in velvety tomato makhani gravy.',
    price: 495,
    imageUrl: 'https://example.com/butter-chicken.jpg',
    dietaryTags: [DietaryTag.nonVeg, DietaryTag.glutenFree],
    modifierGroups: [
      ModifierGroup(
        id: 'mg-bc-portion',
        menuItemId: 'dish-butter-chicken',
        name: 'Portion Size',
        selectionType: ModifierSelectionType.single,
        isRequired: true,
        minSelections: 1,
        maxSelections: 1,
        sortOrder: 1,
        options: [
          ModifierOption(
            id: 'mo-bc-regular',
            groupId: 'mg-bc-portion',
            name: 'Regular',
            priceDelta: 0,
            isDefault: true,
            sortOrder: 1,
          ),
          ModifierOption(
            id: 'mo-bc-family',
            groupId: 'mg-bc-portion',
            name: 'Family Bowl',
            priceDelta: 180,
            sortOrder: 2,
          ),
        ],
      ),
    ],
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalStorageCartRepository', () {
    test('saves and reloads CartItems with distinct selectedModifiers across fresh instances', () async {
      const regularCombo = CartItem(
        id: 'ci-1',
        item: butterChicken,
        quantity: 1,
        specialInstructions: 'Less oil',
        selectedModifiers: [
          SelectedModifier(
            groupId: 'mg-bc-portion',
            groupName: 'Portion Size',
            optionId: 'mo-bc-regular',
            optionName: 'Regular',
            priceDelta: 0,
          ),
        ],
      );

      const familyCombo = CartItem(
        id: 'ci-2',
        item: butterChicken,
        quantity: 2,
        selectedModifiers: [
          SelectedModifier(
            groupId: 'mg-bc-portion',
            groupName: 'Portion Size',
            optionId: 'mo-bc-family',
            optionName: 'Family Bowl',
            priceDelta: 180,
          ),
          SelectedModifier(
            groupId: 'mg-bc-addons',
            groupName: 'Add-Ons',
            optionId: 'mo-bc-gravy',
            optionName: 'Extra Makhani Gravy',
            priceDelta: 60,
          ),
        ],
      );

      final writerRepo = LocalStorageCartRepository();
      await writerRepo.saveCart('4', [regularCombo, familyCombo]);

      final readerRepo = LocalStorageCartRepository();
      final loaded = await readerRepo.loadCart('4');

      expect(loaded.length, 2);
      expect(loaded[0], equals(regularCombo));
      expect(loaded[0].unitPrice, 495);
      expect(loaded[0].totalPrice, 495);
      expect(loaded[0].item.modifierGroups.length, 1);

      expect(loaded[1], equals(familyCombo));
      expect(loaded[1].unitPrice, 735);
      expect(loaded[1].totalPrice, 1470);
    });

    test('loads legacy stored JSON without selectedModifiers key cleanly', () async {
      final legacyPayload = jsonEncode([
        {
          'id': 'legacy-1',
          'item': {
            'id': 'dish-garlic-naan',
            'tenant_id': '11111111-1111-4111-8111-000000000001',
            'category_id': 'c-breads',
            'name': 'Roasted Garlic & Coriander Naan',
            'description': 'Clay-oven flatbread.',
            'price': 115.0,
            'image_url': 'https://example.com/naan.jpg',
            'dietary_tags': ['vegetarian'],
            'is_available': true,
          },
          'quantity': 3,
          'specialInstructions': 'Extra crisp',
        },
        {
          'id': 'legacy-2',
          'item': {
            'id': 'dish-dal-bukhara',
            'tenant_id': '11111111-1111-4111-8111-000000000001',
            'category_id': 'c-special',
            'name': 'Smoked Dal Bukhara',
            'description': 'Black urad lentils.',
            'price': 395.0,
            'image_url': 'https://example.com/dal.jpg',
            'dietary_tags': ['vegetarian'],
            'is_available': true,
          },
          'quantity': 1,
          'specialInstructions': null,
          'selectedModifiers': null,
        },
      ]);

      SharedPreferences.setMockInitialValues({
        'table_lens_cart_7': legacyPayload,
      });

      final repo = LocalStorageCartRepository();
      final loaded = await repo.loadCart('7');

      expect(loaded.length, 2);
      expect(loaded[0].id, 'legacy-1');
      expect(loaded[0].quantity, 3);
      expect(loaded[0].specialInstructions, 'Extra crisp');
      expect(loaded[0].selectedModifiers, isEmpty);
      expect(loaded[0].totalPrice, 345);

      expect(loaded[1].id, 'legacy-2');
      expect(loaded[1].selectedModifiers, isEmpty);
      expect(loaded[1].totalPrice, 395);
    });

    test('clearCart removes persisted items for the table', () async {
      const item = CartItem(
        id: 'ci-clear',
        item: butterChicken,
        quantity: 1,
      );

      final repo = LocalStorageCartRepository();
      await repo.saveCart('9', [item]);
      await repo.clearCart('9');

      final freshRepo = LocalStorageCartRepository();
      expect(await freshRepo.loadCart('9'), isEmpty);
    });
  });
}
