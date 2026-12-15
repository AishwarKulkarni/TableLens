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
import 'package:table_lens/ui/molecules/category_pill_molecule.dart';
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
    expect(find.text('Please enter your password.'), findsOneWidget);

    // Bad credentials
    await tester.enterText(
      find.byKey(const Key('staff-email-field')),
      'chef@saffronspice.in',
    );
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

    await tester.tap(find.widgetWithText(FilledButton, 'Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to kitchen'));
    await tester.pumpAndSettle();

    expect(find.text('Order Dispatched!'), findsOneWidget);
  });

  testWidgets(
      'Kitchen queue groups FIFO orders with modifiers & notes and advances status syncing guest OrderCubit',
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

    final guestOrderCubit = OrderCubit(
      SupabaseOrderRepository(remoteDataSource: orderDs),
    );
    addTearDown(guestOrderCubit.close);
    guestOrderCubit.bindSession(tableNumber: '5', tenantId: 'saffron-spice');
    await tester.pump();
    expect(guestOrderCubit.state.orderHistory.single.status, OrderStatus.dispatched);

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
    expect(find.text('1x Old Delhi Butter Chicken'), findsOneWidget);
    expect(find.text('Family Bowl • Extra Spicy'), findsOneWidget);
    expect(find.text('Note: "Less oil please"'), findsOneWidget);
    expect(find.text('Start Preparing'), findsOneWidget);

    // Advance: Dispatched -> In Preparation
    await tester.tap(find.text('Start Preparing'));
    await tester.pumpAndSettle();
    expect(find.text('Mark Served'), findsOneWidget);
    expect(
      guestOrderCubit.state.orderHistory.single.status,
      OrderStatus.inPreparation,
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
    expect(find.text('Mark Settled'), findsOneWidget);
    expect(
      guestOrderCubit.state.orderHistory.single.status,
      OrderStatus.served,
    );

    // Advance: Served -> Paid/Settled (removed from active guest & staff view)
    await tester.tap(find.text('Mark Settled'));
    await tester.pumpAndSettle();
    expect(find.text('No active kitchen orders'), findsOneWidget);
    expect(guestOrderCubit.state.orderHistory, isEmpty);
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

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Guest requests'));
    await tester.pumpAndSettle();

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
