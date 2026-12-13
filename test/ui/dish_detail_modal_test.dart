import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/dish_modifier.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/ui/organisms/cart_overlay_organism.dart';
import 'package:table_lens/ui/organisms/dish_detail_modal_organism.dart';

void main() {
  const butterChicken = MenuItem(
    id: 'dish-butter-chicken',
    categoryId: 'c-special',
    name: 'Old Delhi Butter Chicken',
    description: 'Char-grilled chicken in makhani gravy.',
    price: 495,
    imageUrl: '',
    dietaryTags: [DietaryTag.nonVeg],
    rating: 4.9,
    modifierGroups: [
      ModifierGroup(
        id: 'mg-spice',
        menuItemId: 'dish-butter-chicken',
        name: 'Spice Level',
        selectionType: ModifierSelectionType.single,
        isRequired: true,
        minSelections: 1,
        maxSelections: 1,
        sortOrder: 1,
        options: [
          ModifierOption(
            id: 'mo-mild',
            groupId: 'mg-spice',
            name: 'Mild',
            priceDelta: 0,
            sortOrder: 1,
          ),
          ModifierOption(
            id: 'mo-classic',
            groupId: 'mg-spice',
            name: 'Classic',
            priceDelta: 0,
            isDefault: true,
            sortOrder: 2,
          ),
        ],
      ),
      ModifierGroup(
        id: 'mg-portion',
        menuItemId: 'dish-butter-chicken',
        name: 'Portion Size',
        selectionType: ModifierSelectionType.single,
        isRequired: true,
        minSelections: 1,
        maxSelections: 1,
        sortOrder: 2,
        options: [
          ModifierOption(
            id: 'mo-regular',
            groupId: 'mg-portion',
            name: 'Regular',
            priceDelta: 0,
            isDefault: true,
            sortOrder: 1,
          ),
          ModifierOption(
            id: 'mo-family',
            groupId: 'mg-portion',
            name: 'Family Bowl',
            priceDelta: 180,
            sortOrder: 2,
          ),
        ],
      ),
      ModifierGroup(
        id: 'mg-addons',
        menuItemId: 'dish-butter-chicken',
        name: 'Add-Ons',
        selectionType: ModifierSelectionType.multiple,
        isRequired: false,
        minSelections: 0,
        maxSelections: 1,
        sortOrder: 3,
        options: [
          ModifierOption(
            id: 'mo-gravy',
            groupId: 'mg-addons',
            name: 'Extra Makhani Gravy',
            priceDelta: 60,
            sortOrder: 1,
          ),
          ModifierOption(
            id: 'mo-butter',
            groupId: 'mg-addons',
            name: 'Cultured White Butter',
            priceDelta: 40,
            sortOrder: 2,
          ),
          ModifierOption(
            id: 'mo-truffle',
            groupId: 'mg-addons',
            name: 'Black Truffle Oil',
            priceDelta: 120,
            isAvailable: false,
            sortOrder: 3,
          ),
        ],
      ),
    ],
  );

  const unresolvedRequiredDish = MenuItem(
    id: 'dish-custom-curry',
    categoryId: 'c-curries',
    name: 'Chef Curry Bowl',
    description: 'Pick your base.',
    price: 350,
    imageUrl: '',
    modifierGroups: [
      ModifierGroup(
        id: 'mg-base',
        menuItemId: 'dish-custom-curry',
        name: 'Curry Base',
        selectionType: ModifierSelectionType.single,
        isRequired: true,
        minSelections: 1,
        maxSelections: 1,
        options: [
          ModifierOption(
            id: 'mo-makhani',
            groupId: 'mg-base',
            name: 'Makhani',
            priceDelta: 0,
          ),
          ModifierOption(
            id: 'mo-kadai',
            groupId: 'mg-base',
            name: 'Kadai',
            priceDelta: 30,
          ),
        ],
      ),
    ],
  );

  group('DishDetailModalOrganism', () {
    testWidgets('preselects defaults, updates live price, enforces maxSelections, and submits modifiers',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int? submittedQty;
      String? submittedNotes;
      List<SelectedModifier>? submittedModifiers;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DishDetailModalOrganism(
              item: butterChicken,
              onAddToCartWithModifiers: (qty, notes, mods) {
                submittedQty = qty;
                submittedNotes = notes;
                submittedModifiers = mods;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default price is 495 (Classic + Regular)
      expect(find.text('₹ 495'), findsNWidgets(2));
      expect(find.text('Required'), findsNWidgets(2));
      expect(find.text('Optional'), findsOneWidget);

      // Select Family Bowl (+180 -> 675)
      await tester.ensureVisible(find.text('Family Bowl'));
      await tester.tap(find.text('Family Bowl'));
      await tester.pumpAndSettle();
      expect(find.text('₹ 675'), findsNWidgets(2));

      // Select Extra Makhani Gravy (+60 -> 735)
      await tester.ensureVisible(find.text('Extra Makhani Gravy'));
      await tester.tap(find.text('Extra Makhani Gravy'));
      await tester.pumpAndSettle();
      expect(find.text('₹ 735'), findsNWidgets(2));

      // maxSelections = 1 blocks adding Cultured White Butter
      await tester.tap(find.text('Cultured White Butter'));
      await tester.pumpAndSettle();
      expect(find.text('₹ 735'), findsNWidgets(2));

      // Unavailable option is ignored
      await tester.tap(find.text('Black Truffle Oil'));
      await tester.pumpAndSettle();
      expect(find.text('₹ 735'), findsNWidgets(2));

      // Increment quantity to 2 -> 1470
      await tester.ensureVisible(find.byTooltip('Increase quantity'));
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pumpAndSettle();
      expect(find.text('₹ 1470'), findsNWidgets(2));

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Extra crisp');
      await tester.ensureVisible(find.text('Add to Cart'));
      await tester.tap(find.text('Add to Cart'));
      await tester.pumpAndSettle();

      expect(submittedQty, 2);
      expect(submittedNotes, 'Extra crisp');
      expect(
        submittedModifiers?.map((m) => m.optionName).toList(),
        ['Classic', 'Family Bowl', 'Extra Makhani Gravy'],
      );
    });

    testWidgets('blocks submission and shows inline prompt when required group is unselected',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var called = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DishDetailModalOrganism(
              item: unresolvedRequiredDish,
              onAddToCartWithModifiers: (_, _, _) => called = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Please select an option for Curry Base.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Add to Cart'));
      await tester.tap(find.text('Add to Cart'));
      await tester.pumpAndSettle();
      expect(called, false);

      await tester.ensureVisible(find.text('Kadai'));
      await tester.tap(find.text('Kadai'));
      await tester.pumpAndSettle();

      expect(
        find.text('Please select an option for Curry Base.'),
        findsNothing,
      );
      expect(find.text('₹ 380'), findsNWidgets(2));

      await tester.tap(find.text('Add to Cart'));
      await tester.pumpAndSettle();
      expect(called, true);
    });

    testWidgets('pops DishDetailModalOrganism before invoking callback so pushed dialogs stay visible',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => DishDetailModalOrganism(
                      item: butterChicken,
                      onAddToCartWithModifiers: (_, _, _) {
                        showDialog<void>(
                          context: context,
                          builder: (_) => const AlertDialog(
                            title: Text('Enter Table'),
                          ),
                        );
                      },
                    ),
                  );
                },
                child: const Text('Open Dish'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dish'));
      await tester.pumpAndSettle();
      expect(find.byType(DishDetailModalOrganism), findsOneWidget);

      await tester.ensureVisible(find.text('Add to Cart'));
      await tester.tap(find.text('Add to Cart'));
      await tester.pumpAndSettle();

      expect(find.byType(DishDetailModalOrganism), findsNothing);
      expect(find.text('Enter Table'), findsOneWidget);
    });
  });

  group('CartOverlayOrganism error preservation & modifier display', () {
    testWidgets('displays modifier summaries and inline error banner without clearing cart items',
        (WidgetTester tester) async {
      var dismissed = false;
      final item = CartItem(
        id: 'ci-1',
        item: butterChicken,
        quantity: 2,
        specialInstructions: 'Less spicy',
        selectedModifiers: const [
          SelectedModifier(
            groupId: 'mg-spice',
            groupName: 'Spice Level',
            optionId: 'mo-classic',
            optionName: 'Classic',
            priceDelta: 0,
          ),
          SelectedModifier(
            groupId: 'mg-portion',
            groupName: 'Portion Size',
            optionId: 'mo-family',
            optionName: 'Family Bowl',
            priceDelta: 180,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CartOverlayOrganism(
              items: [item],
              tableNumber: '5',
              totalAmount: item.totalPrice,
              isSubmitting: false,
              errorMessage: 'Dish "Old Delhi Butter Chicken" is currently unavailable.',
              onDismissError: () => dismissed = true,
              onUpdateQuantity: (_, _) {},
              onEditItem: (_) {},
              onClearCart: () {},
              onSubmitOrder: () {},
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Dish "Old Delhi Butter Chicken" is currently unavailable.'),
        findsOneWidget,
      );
      expect(find.text('Old Delhi Butter Chicken'), findsOneWidget);
      expect(find.text('Classic • Family Bowl'), findsOneWidget);
      expect(find.text('Note: "Less spicy"'), findsOneWidget);
      expect(find.text('₹ 1350'), findsNWidgets(2));

      await tester.tap(find.byTooltip('Dismiss error'));
      expect(dismissed, true);
    });
  });
}
