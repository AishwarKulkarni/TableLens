import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/order_cubit.dart';
import 'package:table_lens/data/dtos/dtos.dart';
import 'package:table_lens/data/repositories/supabase_menu_repository.dart';
import 'package:table_lens/data/repositories/supabase_order_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_auth_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_console_repository.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/domain/entities/table_order.dart';
import 'package:table_lens/main.dart';
import 'package:table_lens/ui/molecules/bottom_nav_molecule.dart';
import 'package:table_lens/ui/molecules/category_pill_molecule.dart';
import 'package:table_lens/ui/molecules/staff_order_round_card_molecule.dart';
import 'package:table_lens/ui/organisms/staff_sign_in_organism.dart';
import 'package:table_lens/ui/organisms/table_qr_generator_organism.dart';

import '../helpers/fake_data_sources.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildStaffApp({
    Uri? initialUri,
    FakeMenuRemoteDataSource? menuDataSource,
    FakeOrderRemoteDataSource? orderDataSource,
    FakeStaffRemoteDataSource? staffDataSource,
  }) {
    final menuDs = menuDataSource ?? FakeMenuRemoteDataSource();
    final orderDs = orderDataSource ??
        FakeOrderRemoteDataSource(menuDataSource: menuDs);
    final staffDs =
        staffDataSource ?? FakeStaffRemoteDataSource(orderDataSource: orderDs);

    return TableLensApp(
      initialUri: initialUri ?? Uri.parse('https://tablelens.app/staff'),
      menuRepository: SupabaseMenuRepository(remoteDataSource: menuDs),
      orderRepository: SupabaseOrderRepository(remoteDataSource: orderDs),
      staffAuthRepository:
          SupabaseStaffAuthRepository(remoteDataSource: staffDs),
      staffConsoleRepository:
          SupabaseStaffConsoleRepository(remoteDataSource: staffDs),
    );
  }

  testWidgets(
      'Unauthenticated /staff shows StaffSignInOrganism, validates inputs, handles bad credentials, and signs in',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final orderDs = FakeOrderRemoteDataSource();
    final staffDs = FakeStaffRemoteDataSource(orderDataSource: orderDs);
    addTearDown(staffDs.dispose);
    addTearDown(orderDs.dispose);

    await tester.pumpWidget(
      buildStaffApp(orderDataSource: orderDs, staffDataSource: staffDs),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StaffSignInOrganism), findsOneWidget);
    expect(
      find.text('Saffron & Spice - Indian Kitchen & Tandoor'),
      findsOneWidget,
    );

    // Inline validation on empty submit
    await tester.tap(find.byKey(const Key('staff-sign-in-button')));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your staff email.'), findsOneWidget);
    expect(find.byKey(const Key('staff-password-field')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('staff-email-field')),
      'chef@saffronspice.in',
    );
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('staff-sign-in-button')));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your password.'), findsOneWidget);

    // Bad credentials
    await tester.enterText(
      find.byKey(const Key('staff-password-field')),
      'wrong-pass',
    );
    await tester.tap(find.byKey(const Key('staff-sign-in-button')));
    await tester.pumpAndSettle();
    expect(find.text('Invalid login credentials.'), findsOneWidget);
    expect(find.byType(StaffSignInOrganism), findsOneWidget);

    // Valid credentials
    await tester.enterText(
      find.byKey(const Key('staff-password-field')),
      'password123',
    );
    await tester.tap(find.byKey(const Key('staff-sign-in-button')));
    await tester.pumpAndSettle();

    expect(find.byType(StaffSignInOrganism), findsNothing);
    expect(find.textContaining('Chef Aarav'), findsOneWidget);
    expect(find.text('Staff dashboard'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Kitchen Queue'), findsOneWidget);
    expect(find.text('Service Requests'), findsOneWidget);
    expect(find.text('Table QR Codes'), findsOneWidget);

    await tester.tap(find.text('QR tools'));
    await tester.pumpAndSettle();
    expect(find.byType(TableQrGeneratorOrganism), findsOneWidget);
  });

  testWidgets('Staff signup stays usable on a phone and after resizing', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final orderDs = FakeOrderRemoteDataSource();
    final staffDs = FakeStaffRemoteDataSource(orderDataSource: orderDs);
    addTearDown(staffDs.dispose);
    addTearDown(orderDs.dispose);
    await tester.pumpWidget(
      buildStaffApp(orderDataSource: orderDs, staffDataSource: staffDs),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your staff account'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final email = find.byKey(const Key('staff-email-field'));
    final password = find.byKey(const Key('staff-password-field'));
    await tester.ensureVisible(email);
    await tester.enterText(email, 'new@restaurant.com');
    await tester.ensureVisible(find.text('Continue with email'));
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.ensureVisible(password);
    await tester.enterText(password, 'short');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(staffDs.lastSignUpEmail, isNull);
    expect(tester.takeException(), isNull);

    tester.view.resetViewInsets();
    tester.view.physicalSize = const Size(720, 700);
    await tester.pumpAndSettle();
    expect(tester.getSize(email).width, 380);
    expect(tester.widget<TextFormField>(password).controller?.text, 'short');
    expect(tester.takeException(), isNull);

    await tester.enterText(password, 'safe-test-password');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(staffDs.lastSignUpEmail, 'new@restaurant.com');
    expect(find.text('Staff sign in'), findsOneWidget);
    expect(find.textContaining('activate your staff access'), findsOneWidget);
    expect(await staffDs.restoreSession(), isNull);
    expect(find.text('Staff dashboard'), findsNothing);
  });

  testWidgets(
      'Persists staff session across reload and sign-out does not break guest ordering',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final menuDs = FakeMenuRemoteDataSource();
    final orderDs = FakeOrderRemoteDataSource(menuDataSource: menuDs);
    final staffDs = FakeStaffRemoteDataSource(orderDataSource: orderDs);
    addTearDown(staffDs.dispose);
    addTearDown(orderDs.dispose);

    staffDs.seedCurrentUser(
      const StaffUserDto(
        id: 'staff-1',
        userId: 'auth-staff-1',
        tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
        tenantSlug: FakeStaffRemoteDataSource.defaultTenantSlug,
        role: 'manager',
        displayName: 'Chef Aarav',
        email: 'chef@saffronspice.in',
        isActive: true,
      ),
    );

    await tester.pumpWidget(
      buildStaffApp(
        menuDataSource: menuDs,
        orderDataSource: orderDs,
        staffDataSource: staffDs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StaffSignInOrganism), findsNothing);
    expect(find.textContaining('Chef Aarav'), findsOneWidget);

    // Sign out returns to sign-in gate
    await tester.tap(find.byKey(const Key('staff-sign-out-button')));
    await tester.pumpAndSettle();
    expect(find.byType(StaffSignInOrganism), findsOneWidget);

    // Guest anonymous ordering still works independently (simulate fresh page load)
    await tester.pumpWidget(
      TableLensApp(
        key: const ValueKey('guest-app'),
        initialUri: Uri.parse('https://tablelens.app/table/8'),
        menuRepository: SupabaseMenuRepository(remoteDataSource: menuDs),
        orderRepository: SupabaseOrderRepository(remoteDataSource: orderDs),
        staffAuthRepository:
            SupabaseStaffAuthRepository(remoteDataSource: staffDs),
        staffConsoleRepository:
            SupabaseStaffConsoleRepository(remoteDataSource: staffDs),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavMolecule), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to kitchen'));
    await tester.pumpAndSettle();

    expect(find.text('Order Dispatched!'), findsOneWidget);
  });

  testWidgets(
      'Kitchen and Service Requests stay in sync through table settlement',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final menuDs = FakeMenuRemoteDataSource();
    final orderDs = FakeOrderRemoteDataSource(menuDataSource: menuDs);
    final staffDs = FakeStaffRemoteDataSource(orderDataSource: orderDs);
    addTearDown(staffDs.dispose);
    addTearDown(orderDs.dispose);

    staffDs.seedCurrentUser(
      const StaffUserDto(
        id: 'staff-1',
        userId: 'auth-staff-1',
        tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
        tenantSlug: FakeStaffRemoteDataSource.defaultTenantSlug,
        role: 'kitchen',
        displayName: 'Chef Aarav',
        email: 'chef@saffronspice.in',
        isActive: true,
      ),
    );

    final now = DateTime.now();
    staffDs.seedOrder(
      OrderDto(
        id: 'ord-5-1',
        tenantId: FakeStaffRemoteDataSource.defaultTenantSlug,
        tableNumber: '5',
        status: 'dispatched',
        totalAmount: 675,
        roundNumber: 1,
        createdAt: now.subtract(const Duration(minutes: 4)),
        items: const [
          OrderItemDto(
            id: 'oi-1',
            orderId: 'ord-5-1',
            menuItemId: 'dish-butter-chicken',
            itemName: 'Old Delhi Butter Chicken',
            unitPrice: 675,
            quantity: 1,
            specialInstructions: 'Less oil please',
            selectedModifiers: [
              SelectedModifierDto(
                groupId: 'mg-bc-portion',
                groupName: 'Portion Size',
                optionId: 'mo-bc-family',
                optionName: 'Family Bowl',
                priceDelta: 180,
              ),
              SelectedModifierDto(
                groupId: 'mg-bc-spice',
                groupName: 'Spice Level',
                optionId: 'mo-bc-extra-spicy',
                optionName: 'Extra Spicy',
                priceDelta: 0,
              ),
            ],
          ),
        ],
      ),
    );

    staffDs.seedOrder(
      OrderDto(
        id: 'ord-5-2',
        tenantId: FakeStaffRemoteDataSource.defaultTenantSlug,
        tableNumber: '5',
        status: 'served',
        totalAmount: 200,
        roundNumber: 2,
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
    );
    staffDs.seedServiceRequest(
      ServiceRequestDto(
        id: 'req-bill-5',
        tenantId: FakeStaffRemoteDataSource.defaultTenantSlug,
        tableNumber: '5',
        type: 'requestCheck',
        status: 'pending',
        createdAt: now,
      ),
    );

    final guestOrderCubit = OrderCubit(
      SupabaseOrderRepository(remoteDataSource: orderDs),
    );
    addTearDown(guestOrderCubit.close);
    guestOrderCubit.bindSession(tableNumber: '5', tenantId: 'saffron-spice');
    await tester.pump();
    expect(
      guestOrderCubit.state.orderHistory.map((order) => order.status),
      unorderedEquals([OrderStatus.dispatched, OrderStatus.served]),
    );

    await tester.pumpWidget(
      buildStaffApp(
        menuDataSource: menuDs,
        orderDataSource: orderDs,
        staffDataSource: staffDs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 table with open orders'), findsOneWidget);
    await tester.tap(find.text('Open kitchen queue'));
    await tester.pumpAndSettle();

    expect(find.text('Table 5'), findsOneWidget);
    expect(find.text('Round 1'), findsOneWidget);
    expect(find.text('Round 2'), findsOneWidget);
    expect(find.text('₹ 875'), findsOneWidget);
    expect(find.text('1x Old Delhi Butter Chicken'), findsOneWidget);
    expect(find.text('Family Bowl • Extra Spicy'), findsOneWidget);
    expect(find.text('Note: "Less oil please"'), findsOneWidget);
    expect(find.text('Start Preparing'), findsOneWidget);

    final settleButton = find.widgetWithText(FilledButton, 'Mark Settled');
    final serviceSettleButton = find.widgetWithText(
      FilledButton,
      'Settle Table',
    );
    expect(settleButton, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(StaffOrderRoundCardMolecule),
        matching: settleButton,
      ),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(CategoryPillMolecule, 'Served'));
    await tester.pumpAndSettle();
    expect(find.text('Round 1'), findsNothing);
    expect(find.text('₹ 875'), findsOneWidget);
    expect(tester.widget<FilledButton>(settleButton).onPressed, isNull);
    await tester.tap(find.widgetWithText(CategoryPillMolecule, 'All'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Service Requests'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(serviceSettleButton).onPressed, isNull);
    await tester.tap(find.text('Acknowledge'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kitchen Queue'));
    await tester.pumpAndSettle();
    expect(find.text('Request Bill'), findsOneWidget);
    expect(find.text('Acknowledged'), findsOneWidget);

    // Advance: Dispatched -> In Preparation
    await tester.tap(find.text('Start Preparing'));
    await tester.pumpAndSettle();
    expect(find.text('Mark Served'), findsOneWidget);
    expect(
      guestOrderCubit.state.orderHistory.map((order) => order.status),
      unorderedEquals([OrderStatus.inPreparation, OrderStatus.served]),
    );

    // Filter chip checks
    await tester.tap(find.widgetWithText(CategoryPillMolecule, 'Dispatched'));
    await tester.pumpAndSettle();
    expect(find.text('No orders matching "Dispatched"'), findsOneWidget);

    await tester.tap(find.widgetWithText(CategoryPillMolecule, 'In Preparation'));
    await tester.pumpAndSettle();
    expect(find.text('1x Old Delhi Butter Chicken'), findsOneWidget);

    await tester.tap(find.widgetWithText(CategoryPillMolecule, 'All'));
    await tester.pumpAndSettle();

    // Advance: In Preparation -> Served
    await tester.tap(find.text('Mark Served'));
    await tester.pumpAndSettle();
    expect(settleButton, findsOneWidget);
    expect(tester.widget<FilledButton>(settleButton).onPressed, isNotNull);
    expect(
      guestOrderCubit.state.orderHistory.map((order) => order.status),
      [OrderStatus.served, OrderStatus.served],
    );

    await tester.tap(find.text('Service Requests'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(serviceSettleButton).onPressed,
      isNotNull,
    );

    await tester.tap(find.text('Kitchen Queue'));
    await tester.pumpAndSettle();
    await tester.tap(settleButton);
    await tester.pumpAndSettle();
    expect(find.text('No active kitchen orders'), findsOneWidget);
    expect(guestOrderCubit.state.orderHistory, isEmpty);

    await tester.tap(find.text('Service Requests'));
    await tester.pumpAndSettle();
    expect(find.text('No active service requests'), findsOneWidget);
  });

  testWidgets(
      'Service request feed triages Call Waiter and atomically settles Request Bill',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final menuDs = FakeMenuRemoteDataSource();
    final orderDs = FakeOrderRemoteDataSource(menuDataSource: menuDs);
    final staffDs = FakeStaffRemoteDataSource(orderDataSource: orderDs);
    addTearDown(staffDs.dispose);
    addTearDown(orderDs.dispose);

    staffDs.seedCurrentUser(
      const StaffUserDto(
        id: 'staff-1',
        userId: 'auth-staff-1',
        tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
        tenantSlug: FakeStaffRemoteDataSource.defaultTenantSlug,
        role: 'waitstaff',
        displayName: 'Meera',
        email: 'meera@saffronspice.in',
        isActive: true,
      ),
    );

    final now = DateTime.now();
    staffDs.seedOrder(
      OrderDto(
        id: 'ord-7-1',
        tenantId: FakeStaffRemoteDataSource.defaultTenantSlug,
        tableNumber: '7',
        status: 'served',
        totalAmount: 395,
        roundNumber: 1,
        createdAt: now.subtract(const Duration(minutes: 10)),
        items: const [
          OrderItemDto(
            id: 'oi-7-1',
            orderId: 'ord-7-1',
            menuItemId: 'dish-dal-bukhara',
            itemName: 'Smoked Dal Bukhara',
            unitPrice: 395,
            quantity: 1,
          ),
        ],
      ),
    );

    staffDs.seedServiceRequest(
      ServiceRequestDto(
        id: 'req-waiter-3',
        tenantId: FakeStaffRemoteDataSource.defaultTenantSlug,
        tableNumber: '3',
        type: 'callWaiter',
        reason: 'Extra Cutlery',
        status: 'pending',
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
    );
    staffDs.seedServiceRequest(
      ServiceRequestDto(
        id: 'req-bill-7',
        tenantId: FakeStaffRemoteDataSource.defaultTenantSlug,
        tableNumber: '7',
        type: 'requestCheck',
        status: 'pending',
        createdAt: now.subtract(const Duration(minutes: 1)),
      ),
    );

    final guestOrderCubit = OrderCubit(
      SupabaseOrderRepository(remoteDataSource: orderDs),
    );
    addTearDown(guestOrderCubit.close);
    guestOrderCubit.bindSession(tableNumber: '3', tenantId: 'saffron-spice');
    await tester.pump();

    await tester.pumpWidget(
      buildStaffApp(
        menuDataSource: menuDs,
        orderDataSource: orderDs,
        staffDataSource: staffDs,
      ),
    );
    await tester.pumpAndSettle();

    // Badge shows 2 pending requests
    expect(find.text('2'), findsOneWidget);

    expect(find.text('2 pending'), findsOneWidget);

    tester.view.physicalSize = const Size(320, 700);
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavMolecule), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Requests'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<BottomNavMolecule>(find.byType(BottomNavMolecule)).selectedIndex,
      2,
    );

    tester.view.physicalSize = const Size(1200, 900);
    await tester.pumpAndSettle();

    expect(find.text('Table 3'), findsOneWidget);
    expect(find.text('Extra Cutlery'), findsOneWidget);
    expect(find.text('Table 7'), findsOneWidget);
    expect(find.text('Request Bill'), findsOneWidget);
    expect(find.text('Settle Table'), findsOneWidget);

    // Acknowledge waiter call on Table 3
    final acknowledgeButtons = find.text('Acknowledge');
    expect(acknowledgeButtons, findsNWidgets(2));
    // First tile by recency is Table 7 (1m ago); second is Table 3 (2m ago)
    await tester.tap(acknowledgeButtons.last);
    await tester.pumpAndSettle();

    expect(
      guestOrderCubit.state.activeServiceRequests.single.status,
      ServiceRequestStatus.acknowledged,
    );
    expect(
      guestOrderCubit.state.notificationMessage,
      contains('acknowledged'),
    );

    // Complete waiter call on Table 3
    final completeButtons = find.text('Complete');
    await tester.tap(completeButtons.last);
    await tester.pumpAndSettle();

    expect(find.text('Extra Cutlery'), findsNothing);

    // Atomic Settle Table on Table 7 bill request
    await tester.tap(find.text('Settle Table'));
    await tester.pumpAndSettle();

    expect(find.text('No active service requests'), findsOneWidget);
    expect(find.textContaining('Settled 1 order for Table 7'), findsOneWidget);

    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    expect(find.text('0 tables with open orders'), findsOneWidget);
    expect(find.text('0 pending'), findsOneWidget);

    // Verify Kitchen Queue is also cleared for Table 7
    await tester.tap(find.text('Kitchen Queue'));
    await tester.pumpAndSettle();
    expect(find.text('No active kitchen orders'), findsOneWidget);
  });
}
