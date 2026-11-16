import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/table_session_cubit.dart';
import 'package:table_lens/data/datasources/datasources.dart';
import 'package:table_lens/data/repositories/mock_menu_repository.dart';
import 'package:table_lens/data/repositories/mock_order_repository.dart';
import 'package:table_lens/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildTestableApp({
    Uri? initialUri,
    TableSessionCubit? sessionCubit,
    MockOrderRemoteDataSource? orderDataSource,
  }) {
    return TableLensApp(
      initialUri: initialUri,
      tableSessionCubit: sessionCubit,
      menuRepository: MockMenuRepository(
        remoteDataSource: MockMenuRemoteDataSource(latency: Duration.zero),
      ),
      orderRepository: MockOrderRepository(
        remoteDataSource: orderDataSource ??
            MockOrderRemoteDataSource(
              latency: Duration.zero,
              preparationDelay: Duration.zero,
              servedDelay: Duration.zero,
            ),
      ),
    );
  }

  testWidgets(
      'Renders Kitchen 14 menu by default with KD currency and Kuwait branding',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    expect(find.text('Kitchen 14'), findsAtLeast(1));
    expect(find.text('Salmiya, Hawali, Kuwait'), findsOneWidget);
    expect(find.text('Recommend'), findsOneWidget);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.byKey(const Key('hero-image')), findsOneWidget);
    expect(find.byKey(const Key('brand-logo')), findsOneWidget);
    expect(find.textContaining('KD 3.500'), findsAtLeast(1));
  });

  testWidgets('Renders Sakura Bistro when launched with ?tenant=sakura-bistro',
      (WidgetTester tester) async {
    final uri =
        Uri.parse('https://tablelens.app/?tenant=sakura-bistro&table=3');
    await tester.pumpWidget(buildTestableApp(initialUri: uri));
    await tester.pumpAndSettle();

    expect(find.text('Sakura Bistro'), findsAtLeast(1));
    expect(find.text('Downtown, Seattle, WA'), findsOneWidget);
    expect(find.text('Ramen'), findsOneWidget);
    expect(find.text('Sushi & Rolls'), findsOneWidget);
    expect(find.byKey(const Key('hero-image')), findsOneWidget);
    expect(find.byKey(const Key('brand-logo')), findsOneWidget);
    expect(find.textContaining('USD 16.50'), findsAtLeast(1));
  });

  testWidgets(
      'Dynamically switches tenant from Kitchen 14 to Sakura Bistro via session update',
      (WidgetTester tester) async {
    final sessionCubit = TableSessionCubit();
    await tester.pumpWidget(buildTestableApp(sessionCubit: sessionCubit));
    await tester.pumpAndSettle();

    expect(find.text('Kitchen 14'), findsAtLeast(1));
    expect(find.textContaining('KD 3.500'), findsAtLeast(1));

    // Dynamic switch to sakura-bistro
    await sessionCubit.initializeFromUrl(tenant: 'sakura-bistro', table: '5');
    await tester.pumpAndSettle();

    expect(find.text('Sakura Bistro'), findsAtLeast(1));
    expect(find.text('Downtown, Seattle, WA'), findsOneWidget);
    expect(find.text('Ramen'), findsOneWidget);
    expect(find.textContaining('USD 16.50'), findsAtLeast(1));
    expect(find.text('Kitchen 14'), findsNothing);
  });

  testWidgets(
      'Submitting cart assembles TableOrder, clears cart, and shows summary modal with reactive status progression',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dataSource = MockOrderRemoteDataSource(
      latency: Duration.zero,
      preparationDelay: const Duration(milliseconds: 500),
      servedDelay: const Duration(milliseconds: 500),
    );
    addTearDown(dataSource.dispose);

    final uri = Uri.parse('https://tablelens.app/?tenant=kitchen-14&table=14');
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
    // Allow sheet animation to finish
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // 1. Initial status: Dispatched
    expect(find.text('Order Dispatched!'), findsOneWidget);
    expect(find.text('Round 1 Items'), findsOneWidget);
    expect(find.text('Dispatched'), findsOneWidget);

    // 2. Progression to In Preparation (after 500ms)
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('In Preparation'), findsWidgets);

    // 3. Progression to Served (after another 500ms)
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Order Served!'), findsOneWidget);
    expect(find.text('Served'), findsOneWidget);
  });
}
