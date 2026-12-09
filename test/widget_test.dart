import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/table_session_cubit.dart';
import 'package:table_lens/data/repositories/supabase_menu_repository.dart';
import 'package:table_lens/data/repositories/supabase_order_repository.dart';
import 'package:table_lens/main.dart';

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
  }) {
    return TableLensApp(
      initialUri: initialUri,
      tableSessionCubit: sessionCubit,
      menuRepository: SupabaseMenuRepository(
        remoteDataSource: menuDataSource ?? FakeMenuRemoteDataSource(),
      ),
      orderRepository: SupabaseOrderRepository(
        remoteDataSource: orderDataSource ?? FakeOrderRemoteDataSource(),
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
    expect(find.text("Chef's Special"), findsOneWidget);
    expect(find.text('Tandoor & Kebabs'), findsOneWidget);
    expect(find.byKey(const Key('hero-image')), findsOneWidget);
    expect(find.byKey(const Key('brand-logo')), findsOneWidget);
    expect(find.textContaining('₹ 495'), findsAtLeast(1));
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
    await tester.tap(find.byIcon(Icons.add).first);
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

    final addButtons = find.byIcon(Icons.add);
    expect(addButtons, findsAtLeast(1));
    await tester.tap(addButtons.first);
    await tester.pumpAndSettle();

    final viewCartAction = find.text('View Cart');
    expect(viewCartAction, findsOneWidget);
    await tester.tap(viewCartAction);
    await tester.pumpAndSettle();

    expect(find.text('Send Order to Kitchen'), findsOneWidget);

    await tester.tap(find.text('Send Order to Kitchen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Order Dispatched!'), findsOneWidget);
    expect(find.text('Round 1 Items'), findsOneWidget);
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

    final waiterNavButton = find.byIcon(Icons.notifications_none_rounded);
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

    final addButtons = find.byIcon(Icons.add);
    await tester.tap(addButtons.first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('View Cart'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send Order to Kitchen'));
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
}
