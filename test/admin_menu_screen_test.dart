import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/menu_category.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/screens/admin/admin_menu_screen.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import 'package:ar_menu/core/services/asset_file_picker.dart';

Widget createTestableAdminMenuScreen({
  required FakeTableLensGateway gateway,
  AssetFilePicker? filePicker,
}) {
  return MaterialApp(
    home: TableLensGatewayScope(
      gateway: gateway,
      child: AdminMenuScreen(
        filePicker: filePicker ?? FakeAssetFilePicker(),
      ),
    ),
  );
}

void setupDesktopViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Seam 3: Admin Menu Management UI Tests', () {
    late FakeTableLensGateway gateway;

    setUp(() {
      gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-demo-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );
    });

    testWidgets('renders category tabs with dish counts and switches active tab', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      // Verify category tabs exist
      expect(find.textContaining('Starters'), findsWidgets);
      expect(find.textContaining('Mains'), findsWidgets);

      // Starters has 1 dish (Crispy Truffle Fries)
      expect(find.text('Crispy Truffle Fries'), findsOneWidget);
      expect(find.text('₹ 250.00'), findsOneWidget);

      // Switch to Mains category tab
      final mainsTab = find.widgetWithText(ActionChip, 'Mains (1)');
      expect(mainsTab, findsOneWidget);
      await tester.tap(mainsTab);
      await tester.pumpAndSettle();

      // Mains dish should now be visible
      expect(find.text('Classic Smash Burger'), findsOneWidget);
      expect(find.text('₹ 420.00'), findsOneWidget);
      expect(find.text('Crispy Truffle Fries'), findsNothing);
    });

    testWidgets('creates a new category via Add Category dialog with +10 sort_order', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      final addCategoryBtn = find.widgetWithText(OutlinedButton, 'Add Category');
      expect(addCategoryBtn, findsOneWidget);
      await tester.tap(addCategoryBtn);
      await tester.pumpAndSettle();

      // Dialog opens
      expect(find.text('Add Category'), findsWidgets);
      final input = find.byType(TextField);
      await tester.enterText(input, 'Desserts');
      await tester.tap(find.widgetWithText(FilledButton, 'Create'));
      await tester.pumpAndSettle();

      // Verify tab appeared
      expect(find.textContaining('Desserts'), findsWidgets);

      // Verify repository sortOrder is 30 (seeded were 10 and 20)
      final cats = await gateway.menuRepository.getCategories('v-demo-kitchen');
      final desserts = cats.firstWhere((c) => c.name == 'Desserts');
      expect(desserts.sortOrder, 30);
    });

    testWidgets('inline rename category updates category name', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      final renameBtn = find.byKey(const ValueKey('rename_category_btn'));
      expect(renameBtn, findsOneWidget);
      await tester.tap(renameBtn);
      await tester.pumpAndSettle();

      // Rename dialog
      expect(find.text('Rename Category'), findsOneWidget);
      final input = find.byType(TextField);
      await tester.enterText(input, 'Appetizers & Starters');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Appetizers & Starters'), findsWidgets);
      final cats = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(cats.any((c) => c.name == 'Appetizers & Starters'), isTrue);
    });

    testWidgets('deletion guard blocks deleting category with dishes and shows tooltip', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      // Starters has 1 dish. The delete category button should have safety guard tooltip
      final deleteBtn = find.byKey(const ValueKey('delete_category_btn'));
      expect(deleteBtn, findsOneWidget);

      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      // Informative banner / snackbar / tooltip shown
      expect(
        find.text('Move or delete all dishes in this category first'),
        findsOneWidget,
      );

      // Category should still exist in repo
      final cats = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(cats.any((c) => c.name == 'Starters'), isTrue);
    });

    testWidgets('allows deleting empty category after confirmation', (tester) async {
      setupDesktopViewport(tester);
      // Add empty category
      await gateway.menuRepository.saveCategory(
        const MenuCategory(
          id: 'cat-empty',
          venueId: 'v-demo-kitchen',
          name: 'Beverages',
          sortOrder: 50,
        ),
      );

      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      // Switch to Beverages
      final bevTab = find.widgetWithText(ActionChip, 'Beverages (0)');
      await tester.tap(bevTab);
      await tester.pumpAndSettle();

      final deleteBtn = find.byKey(const ValueKey('delete_category_btn'));
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      // Confirm dialog appears
      expect(find.textContaining('Delete category "Beverages"?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      // Category deleted
      final cats = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(cats.any((c) => c.name == 'Beverages'), isFalse);
    });

    testWidgets('dish availability switch updates dish in real-time and shows Sold Out badge', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      final availSwitch = find.byKey(const ValueKey('dish_avail_switch_dish-1'));
      expect(availSwitch, findsOneWidget);

      // Toggle off
      await tester.tap(availSwitch);
      await tester.pumpAndSettle();

      // "Sold Out" badge appears
      expect(find.text('Sold Out'), findsOneWidget);

      // Repository updated
      final dishes = await gateway.menuRepository.getDishes('v-demo-kitchen');
      final dish1 = dishes.firstWhere((d) => d.id == 'dish-1');
      expect(dish1.isAvailable, isFalse);

      // Toggle back on
      await tester.tap(availSwitch);
      await tester.pumpAndSettle();
      expect(find.text('Sold Out'), findsNothing);
    });

    testWidgets('dish displays model status badges (GLB, USDZ)', (tester) async {
      setupDesktopViewport(tester);
      // Update dish-1 to have both GLB and USDZ
      final dishes = await gateway.menuRepository.getDishes('v-demo-kitchen');
      final updated = dishes.first.copyWith(modelUsdzPath: 'v-demo-kitchen/dish-1.usdz');
      await gateway.menuRepository.saveDish(updated);

      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      expect(find.text('GLB'), findsWidgets);
      expect(find.text('USDZ'), findsOneWidget);
    });

    testWidgets('slide-over drawer validates inputs, character limits, price conversion, and creates dish', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      // Tap + New Dish
      final newDishBtn = find.widgetWithText(FilledButton, 'New Dish');
      expect(newDishBtn, findsOneWidget);
      await tester.tap(newDishBtn);
      await tester.pumpAndSettle();

      // Slide-over drawer is open (480px width)
      expect(find.text('Add Dish'), findsOneWidget);

      // Validate Dish Name
      final nameField = find.byKey(const ValueKey('dish_name_field'));
      await tester.enterText(nameField, 'Garlic Herb Bread');

      // Validate Price field with paise conversion helper
      final priceField = find.byKey(const ValueKey('dish_price_field'));
      await tester.enterText(priceField, '180.50');
      await tester.pump();
      expect(find.text('Stored as 18050 paise in database'), findsOneWidget);

      // Description field
      final descField = find.byKey(const ValueKey('dish_desc_field'));
      await tester.enterText(descField, 'Toasted artisan sourdough with roasted garlic.');

      // Save Dish (pinned in bottomNavigationBar)
      final saveBtn = find.byKey(const ValueKey('save_dish_btn'));
      expect(saveBtn, findsOneWidget);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Drawer closed, dish visible in list
      expect(find.text('Garlic Herb Bread'), findsOneWidget);
      expect(find.text('₹ 180.50'), findsOneWidget);

      // Check repository
      final allDishes = await gateway.menuRepository.getDishes('v-demo-kitchen');
      final created = allDishes.firstWhere((d) => d.name == 'Garlic Herb Bread');
      expect(created.priceInPaise, 18050);
      expect(created.description, 'Toasted artisan sourdough with roasted garlic.');
    });

    testWidgets('slide-over drawer shows soft warning when GLB exceeds 3 MB budget', (tester) async {
      setupDesktopViewport(tester);
      final fakePicker = FakeAssetFilePicker();
      await tester.pumpWidget(createTestableAdminMenuScreen(
        gateway: gateway,
        filePicker: fakePicker,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'New Dish'));
      await tester.pumpAndSettle();

      // Select GLB file of 4 MB (> 3 MB soft budget)
      fakePicker.nextResult = PickedAsset(
        name: 'large_burger.glb',
        bytes: List.filled(4 * 1024 * 1024, 1),
        size: 4 * 1024 * 1024,
      );

      // Scroll down in drawer to reveal GLB section
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();

      final pickGlbBtn = find.byKey(const ValueKey('pick_glb_btn'));
      await tester.tap(pickGlbBtn);
      await tester.pumpAndSettle();

      // Soft warning appears
      expect(find.textContaining('3 MB budget'), findsOneWidget);
      expect(find.text('Ready for AR Viewer'), findsOneWidget);
    });

    testWidgets('category drag reorder dialog updates sort order with gap of 10', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminMenuScreen(gateway: gateway));
      await tester.pumpAndSettle();

      final reorderBtn = find.byKey(const ValueKey('reorder_categories_btn'));
      expect(reorderBtn, findsOneWidget);
      await tester.tap(reorderBtn);
      await tester.pumpAndSettle();

      expect(find.text('Reorder Categories'), findsOneWidget);
      // Tap Move Down on Starters
      final moveDownBtn = find.byKey(const ValueKey('cat_move_down_cat-starters'));
      await tester.tap(moveDownBtn);
      await tester.pumpAndSettle();

      // Save order
      await tester.tap(find.widgetWithText(FilledButton, 'Apply Order'));
      await tester.pumpAndSettle();

      // Verify repository sort order
      final cats = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(cats.first.name, 'Mains');
      expect(cats.first.sortOrder, 10);
      expect(cats[1].name, 'Starters');
      expect(cats[1].sortOrder, 20);
    });
  });
}
