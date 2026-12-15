import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/table_session_cubit.dart';
import 'package:table_lens/data/repositories/supabase_menu_repository.dart';
import 'package:table_lens/data/repositories/supabase_order_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_auth_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_console_repository.dart';
import 'package:table_lens/main.dart';
import 'package:table_lens/ui/molecules/dish_feed_card_molecule.dart';
import 'package:table_lens/ui/molecules/menu_booklet_item_molecule.dart';
import 'package:table_lens/ui/organisms/dish_detail_modal_organism.dart';
import 'package:table_lens/ui/organisms/search_category_bar_organism.dart';
import 'package:table_lens/ui/organisms/staff_sign_in_organism.dart';

import 'helpers/fake_data_sources.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildTestableApp({
    Uri? initialUri,
    TableSessionCubit? sessionCubit,
    FakeMenuRemoteDataSource? menuDataSource,
    FakeOrderRemoteDataSource? orderDataSource,
    FakeStaffRemoteDataSource? staffDataSource,
  }) {
    final menuDs = menuDataSource ?? FakeMenuRemoteDataSource();
    final orderDs = orderDataSource ?? FakeOrderRemoteDataSource();
    final staffDs =
        staffDataSource ?? FakeStaffRemoteDataSource(orderDataSource: orderDs);
    return TableLensApp(
      initialUri: initialUri,
      tableSessionCubit: sessionCubit,
      menuRepository: SupabaseMenuRepository(
        remoteDataSource: menuDs,
      ),
      orderRepository: SupabaseOrderRepository(
        remoteDataSource: orderDs,
      ),
      staffAuthRepository: SupabaseStaffAuthRepository(
        remoteDataSource: staffDs,
      ),
      staffConsoleRepository: SupabaseStaffConsoleRepository(
        remoteDataSource: staffDs,
      ),
    );
  }

  testWidgets(
      'Renders Saffron & Spice Indian menu by default with INR (₹) currency and Bengaluru location',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    expect(
      find.text('Saffron & Spice - Indian Kitchen & Tandoor'),
      findsAtLeast(1),
    );
    expect(find.text('Indiranagar, Bengaluru, India'), findsOneWidget);
    expect(find.text('Old Delhi Butter Chicken'), findsOneWidget);
    expect(
      find.text('Char-grilled tandoori chicken in velvety tomato makhani gravy.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Order'), findsOneWidget);
    expect(find.textContaining('₹ 495'), findsAtLeast(1));
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('Dish Feed bleeds behind the header at width $width',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 844);
      tester.view.padding = const FakeViewPadding(top: 32, left: 12, right: 12);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);

      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(Colors.orange, BlendMode.src);
      final picture = recorder.endRecording();
      final image = picture.toImageSync(2, 2);
      picture.dispose();
      const photoProvider = NetworkImage('https://example.com/butter-chicken.jpg');
      final imageCache = PaintingBinding.instance.imageCache;
      imageCache.putIfAbsent(photoProvider, () {
        return OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: image)),
        );
      });
      addTearDown(() => imageCache.evict(photoProvider));

      await tester.pumpWidget(buildTestableApp());
      await tester.pumpAndSettle();

      final feed = tester.getRect(find.byType(PageView));
      final photo = find.descendant(
        of: find.byType(DishFeedCardMolecule),
        matching: find.byType(RawImage),
      );
      final table = find.byTooltip('Select table');
      expect(feed.center.dx, width / 2);
      expect(feed.width, width > 560 ? 560 : width);
      expect(feed.top, 0);
      expect(tester.getRect(photo), feed);
      expect(tester.getRect(table).top, greaterThanOrEqualTo(32));
      expect(feed.contains(tester.getCenter(table)), isTrue);
      expect(table.hitTestable(), findsOneWidget);
      expect(find.byTooltip('Search dishes'), findsNothing);
      expect(find.widgetWithText(FloatingActionButton, 'Menu'), findsOneWidget);
    });
  }

  testWidgets('Opening and ordering from the booklet preserves the feed page', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      buildTestableApp(initialUri: Uri.parse('https://tablelens.app/table/5')),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(0, -460));
    await tester.pumpAndSettle();
    expect(find.text('Smoked Dal Bukhara').hitTestable(), findsOneWidget);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Menu'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Contents'),
      ).hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(ListTile, 'Biryani & Rice'));
    await tester.pumpAndSettle();

    final dish = find.widgetWithText(
      MenuBookletItemMolecule,
      'Hyderabadi Chicken Dum Biryani',
    );
    final addButton = find.descendant(
      of: dish,
      matching: find.byTooltip('Add to Cart'),
    );
    expect(addButton.hitTestable(), findsOneWidget);
    final photo = tester.widget<Image>(
      find.descendant(of: dish, matching: find.byType(Image)),
    );
    expect(
      photo.image,
      const NetworkImage('https://example.com/biryani.jpg'),
    );
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(find.byType(DishDetailModalOrganism), findsNothing);
    expect(addButton.hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    final feed = tester.widget<PageView>(find.byType(PageView));
    expect(feed.controller?.page, closeTo(1, 0.01));
    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(
      find.text('Hyderabadi Chicken Dum Biryani').hitTestable(),
      findsOneWidget,
    );

    final sheet = find.byType(BottomSheet);
    expect(tester.getSize(sheet).height, closeTo(844 * 0.7, 1));
    await tester.tapAt(const Offset(195, 120));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);

    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();

    expect(find.text('More from the menu'), findsOneWidget);
    final quickAdd = find.byTooltip('Add Old Delhi Butter Chicken');
    await tester.ensureVisible(quickAdd);
    await tester.tap(quickAdd);
    await tester.pumpAndSettle();
    expect(find.text('Old Delhi Butter Chicken').hitTestable(), findsOneWidget);
    expect(find.text('Send to kitchen').hitTestable(), findsOneWidget);

    await tester.tapAt(const Offset(195, 120));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(PageView), findsOneWidget);
  });

  testWidgets('Desktop wheel and keyboard page across Menu Categories', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(find.byType(PageView)),
        scrollDelta: const Offset(0, 90),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Smoked Dal Bukhara').hitTestable(), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(find.text('Crispy Palak Patta Chaat').hitTestable(), findsOneWidget);
  });

  testWidgets('Full-screen search finds dishes and returns to the same feed page',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      buildTestableApp(initialUri: Uri.parse('https://tablelens.app/table/5')),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Smoked Dal Bukhara').hitTestable(), findsOneWidget);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Menu'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(PageView), findsNothing);
    await tester.enterText(find.byType(TextField), 'biryani');
    await tester.pumpAndSettle();
    final dish = find.text('Hyderabadi Chicken Dum Biryani');
    final addToCart = find.byTooltip('Add to Cart');
    expect(dish.hitTestable(), findsOneWidget);
    expect(find.text('Aged basmati rice slow-cooked with saffron and spiced chicken.'), findsOneWidget);
    expect(tester.getCenter(addToCart).dx, greaterThan(tester.getCenter(dish).dx));

    await tester.tap(addToCart);
    await tester.pumpAndSettle();
    expect(find.byType(DishDetailModalOrganism), findsNothing);

    final categoryBar = find.byType(SearchCategoryBarOrganism);
    expect(
      find.descendant(of: categoryBar, matching: find.text("Chef's Special")),
      findsNothing,
    );
    expect(
      find.descendant(of: categoryBar, matching: find.text('Biryani & Rice')),
      findsOneWidget,
    );
    expect(find.text('Favorites'), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    final feed = tester.widget<PageView>(find.byType(PageView));
    expect(feed.controller?.page, closeTo(1, 0.01));
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No table orders yet'), findsOneWidget);
  });

  testWidgets('Booklet category tabs follow scrolling and jump within the menu', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Menu'));
    await tester.pumpAndSettle();

    final selectedTab = find.descendant(
      of: find.byType(SearchCategoryBarOrganism),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.selected == true,
      ),
    );
    Finder selected(String name) =>
        find.descendant(of: selectedTab, matching: find.text(name));

    expect(selected('Contents'), findsOneWidget);
    final backToContents = find.byTooltip('Back to contents');
    expect(backToContents, findsNothing);
    final booklet = find.byType(CustomScrollView);
    await tester.dragFrom(tester.getBottomLeft(booklet) + const Offset(60, -35), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(
      tester.widget<CustomScrollView>(booklet).controller!.offset,
      greaterThan(650),
    );
    expect(selected('Contents'), findsNothing);
    expect(selectedTab, findsOneWidget);
    expect(backToContents, findsOneWidget);

    final biryaniTab = find.widgetWithText(TextButton, 'Biryani & Rice');
    await tester.ensureVisible(biryaniTab);
    await tester.tap(biryaniTab);
    await tester.pumpAndSettle();
    expect(selected('Biryani & Rice'), findsOneWidget);
    final heading = find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.header == true,
      ),
      matching: find.text('Biryani & Rice'),
    );
    expect(
      tester.getTopLeft(heading).dy - tester.getTopLeft(booklet).dy,
      greaterThanOrEqualTo(24),
    );
    expect(
      find.text('Hyderabadi Chicken Dum Biryani').hitTestable(),
      findsOneWidget,
    );

    final tabOffset = tester.widget<CustomScrollView>(booklet).controller!.offset;
    final contentsTab = find.widgetWithText(TextButton, 'Contents');
    await tester.ensureVisible(contentsTab);
    await tester.tap(contentsTab);
    await tester.pumpAndSettle();
    expect(selected('Contents'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Contents'),
      ).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ListTile, 'Biryani & Rice'));
    await tester.pumpAndSettle();
    expect(selected('Biryani & Rice'), findsOneWidget);
    expect(
      tester.widget<CustomScrollView>(booklet).controller!.offset,
      closeTo(tabOffset, 1),
    );
    await tester.tap(backToContents);
    await tester.pumpAndSettle();
    expect(selected('Contents'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Contents'),
      ).hitTestable(),
      findsOneWidget,
    );
    expect(backToContents, findsNothing);
  });

  testWidgets('Tapping a table immediately switches the guest session', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    expect(find.text('Select table'), findsNothing);
    await tester.tap(find.byTooltip('Select table'));
    await tester.pumpAndSettle();
    expect(find.text('Enter table label'), findsNothing);
    expect(find.text('Confirm table'), findsNothing);
    await tester.tap(find.widgetWithText(RadioListTile<String>, 'Table 3'));
    await tester.pumpAndSettle();
    expect(find.text('Select your table'), findsNothing);
    expect(find.widgetWithText(TextButton, '3'), findsOneWidget);
    expect(find.text('Table 3'), findsNothing);

    await tester.tap(find.byTooltip('Change table 3'));
    await tester.pumpAndSettle();
    expect(tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue, '3');
    await tester.tap(find.widgetWithText(RadioListTile<String>, 'Table 3'));
    await tester.pumpAndSettle();
    expect(find.text('Select your table'), findsNothing);
    expect(find.widgetWithText(TextButton, '3'), findsOneWidget);

    await tester.tap(find.byTooltip('Change table 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close table selector'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, '3'), findsOneWidget);

    await tester.tap(find.byTooltip('Change table 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(RadioListTile<String>, 'Table 4'));
    await tester.pumpAndSettle();
    expect(find.text('Select your table'), findsNothing);
    expect(find.widgetWithText(TextButton, '4'), findsOneWidget);
  });

  testWidgets('Table-first URL ?table=5 resolves to Saffron & Spice and binds Table 5',
      (WidgetTester tester) async {
    final uri = Uri.parse('https://tablelens.app/?table=5');
    await tester.pumpWidget(buildTestableApp(initialUri: uri));
    await tester.pumpAndSettle();

    expect(
      find.text('Saffron & Spice - Indian Kitchen & Tandoor'),
      findsAtLeast(1),
    );

    // Adding an item proceeds directly to cart snackbar without table prompt
    await tester.tap(find.widgetWithText(FilledButton, 'Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Cart'));
    await tester.pumpAndSettle();

    expect(find.text('Table 5'), findsWidgets);
  });

  testWidgets('Renders error banner and Retry action when Supabase fails with zero mock fallback',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestableApp(
        menuDataSource: FakeMenuRemoteDataSource(
          shouldThrow: true,
          errorMessage: 'Network offline',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to Load Menu'), findsOneWidget);
    expect(find.textContaining('Network offline'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Order button confirmation dismisses automatically', (tester) async {
    await tester.pumpWidget(
      buildTestableApp(initialUri: Uri.parse('https://tablelens.app/table/5')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Order'));
    await tester.pumpAndSettle();
    expect(find.text('View Cart'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
      'Submitting cart assembles TableOrder, clears cart, and shows summary modal with realtime progression',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dataSource = FakeOrderRemoteDataSource(
      preparationDelay: const Duration(milliseconds: 500),
      servedDelay: const Duration(milliseconds: 500),
    );
    addTearDown(dataSource.dispose);

    final uri = Uri.parse('https://tablelens.app/?table=14');
    await tester.pumpWidget(buildTestableApp(
      initialUri: uri,
      orderDataSource: dataSource,
    ));
    await tester.pumpAndSettle();

    final orderButtons = find.widgetWithText(FilledButton, 'Order');
    expect(orderButtons, findsAtLeast(1));
    await tester.tap(orderButtons.first);
    await tester.pumpAndSettle();

    final viewCartAction = find.text('View Cart');
    expect(viewCartAction, findsOneWidget);
    await tester.tap(viewCartAction);
    await tester.pumpAndSettle();

    expect(find.byType(DishDetailModalOrganism), findsNothing);
    await tester.tap(find.text('Add instructions'));
    await tester.pumpAndSettle();
    expect(find.text('Spice Level'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'No onions');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Note: "No onions"'), findsOneWidget);

    expect(find.text('Send to kitchen'), findsOneWidget);

    await tester.tap(find.text('Send to kitchen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Order Dispatched!'), findsOneWidget);
    expect(find.text('Round 1 Items'), findsOneWidget);
    expect(find.text('Note: "No onions"'), findsOneWidget);
    expect(find.text('Dispatched'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('In Preparation'), findsWidgets);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Order Served!'), findsOneWidget);
    expect(find.text('Served'), findsOneWidget);
  });

  testWidgets(
      'Tapping Waiter icon in mobile bottom nav opens ServiceRequestModalOrganism and submits request with feedback',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dataSource = FakeOrderRemoteDataSource();
    addTearDown(dataSource.dispose);

    final uri = Uri.parse('https://tablelens.app/?table=14');
    await tester.pumpWidget(buildTestableApp(
      initialUri: uri,
      orderDataSource: dataSource,
    ));
    await tester.pumpAndSettle();

    final waiterNavButton = find.text('Service');
    expect(waiterNavButton, findsOneWidget);
    await tester.tap(waiterNavButton);
    await tester.pumpAndSettle();

    expect(find.text('Service Request'), findsOneWidget);
    expect(find.text('Table 14'), findsWidgets);
    expect(find.text('Water Refill'), findsOneWidget);

    await tester.tap(find.text('Water Refill'));
    await tester.pumpAndSettle();

    expect(find.text('Call Waiter for Water Refill'), findsOneWidget);

    await tester.tap(find.text('Call Waiter for Water Refill'));
    await tester.pumpAndSettle();

    expect(find.text('Request Sent!'), findsOneWidget);
    expect(
      find.textContaining('Waiter notified for Table 14 (Water Refill)'),
      findsWidgets,
    );

    await tester.pump(const Duration(milliseconds: 1500));
  });

  testWidgets(
      'Tapping Request Bill in OrderSummaryModalOrganism opens ServiceRequestModalOrganism and submits check request',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dataSource = FakeOrderRemoteDataSource();
    addTearDown(dataSource.dispose);

    final uri = Uri.parse('https://tablelens.app/?table=14');
    await tester.pumpWidget(buildTestableApp(
      initialUri: uri,
      orderDataSource: dataSource,
    ));
    await tester.pumpAndSettle();

    final orderButtons = find.widgetWithText(FilledButton, 'Order');
    await tester.tap(orderButtons.first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('View Cart'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send to kitchen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final requestBillButton = find.text('Request Bill / Check');
    expect(requestBillButton, findsOneWidget);

    await tester.ensureVisible(requestBillButton);
    await tester.pumpAndSettle();

    await tester.tap(requestBillButton);
    await tester.pumpAndSettle();

    expect(find.text('Service Request'), findsOneWidget);
    expect(find.text('Request Bill'), findsWidgets);
    expect(
      find.text('Staff will bring the physical check to Table 14.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'Request Bill'));
    await tester.pumpAndSettle();

    expect(find.text('Request Sent!'), findsOneWidget);
    expect(
      find.textContaining('Bill request sent for Table 14'),
      findsWidgets,
    );

    await tester.pump(const Duration(milliseconds: 1500));
  });

  testWidgets('Deep-link /table/5 binds Table 5 on MenuPage',
      (WidgetTester tester) async {
    final uri = Uri.parse('https://tablelens.app/table/5');
    await tester.pumpWidget(buildTestableApp(initialUri: uri));
    await tester.pumpAndSettle();

    expect(
      find.text('Saffron & Spice - Indian Kitchen & Tandoor'),
      findsAtLeast(1),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Cart'));
    await tester.pumpAndSettle();

    expect(find.text('Table 5'), findsWidgets);
  });

  testWidgets('Deep-link /saffron-spice/table/12 binds Table 12 on MenuPage',
      (WidgetTester tester) async {
    final uri = Uri.parse('https://tablelens.app/saffron-spice/table/12');
    await tester.pumpWidget(buildTestableApp(initialUri: uri));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Cart'));
    await tester.pumpAndSettle();

    expect(find.text('Table 12'), findsWidgets);
  });

  testWidgets('Deep-link /staff renders StaffSignInOrganism',
      (WidgetTester tester) async {
    final staffDs = FakeStaffRemoteDataSource();
    addTearDown(staffDs.dispose);

    final uri = Uri.parse('https://tablelens.app/staff');
    await tester.pumpWidget(
      buildTestableApp(initialUri: uri, staffDataSource: staffDs),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StaffSignInOrganism), findsOneWidget);
    expect(find.text('Continue with email'), findsOneWidget);
  });

  testWidgets('Deep-link /saffron-spice/staff resolves tenant staff console',
      (WidgetTester tester) async {
    final staffDs = FakeStaffRemoteDataSource();
    addTearDown(staffDs.dispose);

    final uri = Uri.parse('https://tablelens.app/saffron-spice/staff');
    await tester.pumpWidget(
      buildTestableApp(initialUri: uri, staffDataSource: staffDs),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StaffSignInOrganism), findsOneWidget);
    expect(
      find.text('Saffron & Spice - Indian Kitchen & Tandoor'),
      findsOneWidget,
    );
  });
}
