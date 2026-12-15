import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_lens/application/cart_cubit.dart';
import 'package:table_lens/application/staff_console_cubit.dart';
import 'package:table_lens/core/config/app_config.dart';
import 'package:table_lens/core/qr/qr_encoder.dart';
import 'package:table_lens/core/qr/qr_sheet_exporter.dart';
import 'package:table_lens/core/routing/tenant_url_resolver.dart';
import 'package:table_lens/data/dtos/dtos.dart';
import 'package:table_lens/data/repositories/local_storage_cart_repository.dart';
import 'package:table_lens/data/repositories/supabase_menu_repository.dart';
import 'package:table_lens/data/repositories/supabase_order_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_auth_repository.dart';
import 'package:table_lens/data/repositories/supabase_staff_console_repository.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/dish_modifier.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/restaurant_profile.dart';
import 'package:table_lens/domain/entities/table_order.dart';
import 'package:table_lens/domain/repositories/cart_repository.dart';
import 'package:table_lens/main.dart';
import 'package:table_lens/ui/organisms/cart_overlay_organism.dart';
import 'package:table_lens/ui/organisms/table_prompt_dialog_organism.dart';

import 'helpers/fake_data_sources.dart';

class _DelayedCartRepository implements CartRepository {
  static const Duration _delay = Duration(milliseconds: 20);
  final Map<String, List<CartItem>> _store = {};

  @override
  Future<List<CartItem>> loadCart(String tableNumber) async {
    await Future<void>.delayed(_delay);
    return List<CartItem>.from(_store[tableNumber] ?? const []);
  }

  @override
  Future<void> saveCart(String tableNumber, List<CartItem> items) async {
    await Future<void>.delayed(_delay);
    _store[tableNumber] = List<CartItem>.from(items);
  }

  @override
  Future<void> clearCart(String tableNumber) async {
    await Future<void>.delayed(_delay);
    _store.remove(tableNumber);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Probe 1: QrEncoder capacity boundaries, UTF-8, & XSS escaping', () {
    test('exact version boundary transitions V1->V2, V4->V5, V6->V7, V9->V10 across EC levels', () {
      // Max byte capacity in Byte mode per ISO/IEC 18004:
      // V1..V9: floor((totalDataCw * 8 - 12) / 8) = totalDataCw - 2
      // V10:    floor((totalDataCw * 8 - 20) / 8) = totalDataCw - 3
      const transitions = [
        (QrErrorCorrectionLevel.medium, 14, 1, 15, 2), // V1 (16cw)->V2
        (QrErrorCorrectionLevel.medium, 62, 4, 63, 5), // V4 (64cw)->V5
        (QrErrorCorrectionLevel.medium, 106, 6, 107, 7), // V6 (108cw)->V7
        (QrErrorCorrectionLevel.medium, 180, 9, 181, 10), // V9 (182cw)->V10
        (QrErrorCorrectionLevel.low, 230, 9, 231, 10), // V9 L (232cw)->V10 L
        (QrErrorCorrectionLevel.quartile, 130, 9, 131, 10), // V9 Q (132cw)->V10 Q
        (QrErrorCorrectionLevel.high, 98, 9, 99, 10), // V9 H (100cw)->V10 H
      ];

      for (final t in transitions) {
        final (ec, maxPrevLen, prevVer, minNextLen, nextVer) = t;
        final mPrev = QrEncoder.encode('A' * maxPrevLen, ecLevel: ec);
        final mNext = QrEncoder.encode('A' * minNextLen, ecLevel: ec);

        expect(mPrev.version, equals(prevVer), reason: 'ec=$ec len=$maxPrevLen');
        expect(mNext.version, equals(nextVer), reason: 'ec=$ec len=$minNextLen');
        expect(_decodeBytePayload(mPrev), equals('A' * maxPrevLen));
        expect(_decodeBytePayload(mNext), equals('A' * minNextLen));
      }

      // Max V10 limits and +1 overflow stepping up to V11
      const maxLimits = [
        (QrErrorCorrectionLevel.low, 271),
        (QrErrorCorrectionLevel.medium, 213),
        (QrErrorCorrectionLevel.quartile, 151),
        (QrErrorCorrectionLevel.high, 119),
      ];
      for (final (ec, maxLen) in maxLimits) {
        final m = QrEncoder.encode('Z' * maxLen, ecLevel: ec);
        expect(m.version, equals(10));
        expect(_decodeBytePayload(m), equals('Z' * maxLen));
        expect(
          QrEncoder.encode('Z' * (maxLen + 1), ecLevel: ec).version,
          equals(11),
        );
      }
    });

    test('multi-byte UTF-8 payloads near V1/V9/V10 byte boundaries use UTF-8 byte count', () {
      // '₹' is 3 UTF-8 bytes; 5 chars = 15 UTF-8 bytes -> exceeds V1-M (14 bytes), fits V2-M.
      final fiveRupees = '₹' * 5;
      expect(fiveRupees.length, equals(5));
      expect(utf8.encode(fiveRupees).length, equals(15));
      final mRupees = QrEncoder.encode(fiveRupees, ecLevel: QrErrorCorrectionLevel.medium);
      expect(mRupees.version, equals(2));
      expect(_decodeBytePayload(mRupees), equals(fiveRupees));

      // 'é' is 2 UTF-8 bytes; 90 chars = 180 bytes -> V9-M, 91 chars = 182 bytes -> V10-M.
      final v9Utf8 = 'é' * 90;
      final v10Utf8 = 'é' * 91;
      expect(QrEncoder.encode(v9Utf8, ecLevel: QrErrorCorrectionLevel.medium).version, equals(9));
      final m10 = QrEncoder.encode(v10Utf8, ecLevel: QrErrorCorrectionLevel.medium);
      expect(m10.version, equals(10));
      expect(_decodeBytePayload(m10), equals(v10Utf8));

      // Flag emoji '🇮🇳' is 8 UTF-8 bytes; 15 emojis = 120 bytes -> exceeds V10-H (119 bytes), fits V11-H.
      final fifteenFlags = '🇮🇳' * 15;
      expect(utf8.encode(fifteenFlags).length, equals(120));
      expect(
        QrEncoder.encode(fifteenFlags, ecLevel: QrErrorCorrectionLevel.high).version,
        equals(11),
      );
    });

    test('QrSheetBuilder blocks vbscript/data:text/html and escapes SVG/HTML attributes', () {
      for (final dangerousLogo in [
        'vbscript:msgbox(1)',
        '  javascript:alert(1)',
        'DATA:TEXT/HTML,<script>alert(1)</script>',
        'file:///etc/passwd',
      ]) {
        final profile = RestaurantProfile(
          id: 't1',
          name: 'Test "Cafe" <svg onload=alert(1)>',
          location: 'Line 1 </title><script>alert(2)</script>',
          logoUrl: dangerousLogo,
          heroImageUrl: '',
        );
        final card = QrTableCardData(
          tableLabel: 'Patio "1" & <script>',
          url: 'https://tablelens.app/table/Patio%201?x="a"&y=<b>',
          matrix: QrEncoder.encode('https://tablelens.app/table/Patio%201'),
        );
        final html = QrSheetBuilder.buildPrintableHtml(
          profile: profile,
          cards: [card],
        );
        expect(html, isNot(contains('<img class="logo"')), reason: dangerousLogo);
        expect(html, isNot(contains('<script>alert(')));
        expect(html, isNot(contains('</title><script>')));
        expect(html, contains('logo-fallback'));
      }

      // Safe data:image/png URL is allowed but still HTML-escaped
      const safeDataProfile = RestaurantProfile(
        id: 't1',
        name: 'Safe',
        location: 'Loc',
        logoUrl: 'data:image/png;base64,AAAA"onclick="evil()',
        heroImageUrl: '',
      );
      final htmlSafe = QrSheetBuilder.buildPrintableHtml(
        profile: safeDataProfile,
        cards: [
          QrTableCardData(
            tableLabel: '1',
            url: 'https://tablelens.app/table/1',
            matrix: QrEncoder.encode('https://tablelens.app/table/1'),
          ),
        ],
      );
      expect(htmlSafe, contains('&quot;onclick=&quot;evil()'));
      expect(htmlSafe, isNot(contains('"onclick="')));
    });
  });

  group('Probe 2: TenantUrlResolver edge cases', () {
    test('handles encoded table labels, trailing slashes, staff=0 vs staff=1, and /table/5 vs /#/table/5', () {
      expect(
        TenantUrlResolver.resolve(Uri.parse('https://app.tablelens.com/table/Patio%201')),
        equals(
          const ResolvedUrlSession(
            tenantId: AppConfig.defaultTenantId,
            tableNumber: 'Patio 1',
            routeType: AppRouteType.menu,
          ),
        ),
      );
      expect(
        TenantUrlResolver.resolve(Uri.parse('https://app.tablelens.com/#/table/Patio%201')),
        equals(
          const ResolvedUrlSession(
            tenantId: AppConfig.defaultTenantId,
            tableNumber: 'Patio 1',
            routeType: AppRouteType.menu,
          ),
        ),
      );
      expect(
        TenantUrlResolver.resolve(Uri.parse('https://app.tablelens.com/bistro-42/staff/')),
        equals(
          const ResolvedUrlSession(
            tenantId: 'bistro-42',
            tableNumber: null,
            routeType: AppRouteType.staff,
          ),
        ),
      );
      expect(
        TenantUrlResolver.resolve(Uri.parse('https://app.tablelens.com/staff?tenant=bistro-42&table=5')),
        equals(
          const ResolvedUrlSession(
            tenantId: 'bistro-42',
            tableNumber: null,
            routeType: AppRouteType.staff,
          ),
        ),
      );
      expect(
        TenantUrlResolver.resolve(Uri.parse('https://app.tablelens.com/?staff=0&table=3')),
        equals(
          const ResolvedUrlSession(
            tenantId: AppConfig.defaultTenantId,
            tableNumber: '3',
            routeType: AppRouteType.menu,
          ),
        ),
      );
      expect(
        TenantUrlResolver.resolve(Uri.parse('https://app.tablelens.com/?staff=1&table=3')),
        equals(
          const ResolvedUrlSession(
            tenantId: AppConfig.defaultTenantId,
            tableNumber: null,
            routeType: AppRouteType.staff,
          ),
        ),
      );
    });

    test('BUG PROBE: plain anchor fragment #section on /table/5 should not hijack tenantId', () {
      final resolved = TenantUrlResolver.resolve(
        Uri.parse('https://app.tablelens.com/table/5#desserts'),
      );
      // Expected: tenantId should remain default ('saffron-spice'), NOT 'desserts'.
      expect(resolved.tenantId, equals(AppConfig.defaultTenantId));
      expect(resolved.tableNumber, equals('5'));
      expect(resolved.routeType, equals(AppRouteType.menu));
    });
  });

  group('Probe 3: Cart, Modifiers, OrderItemDto, StaffConsole, & MenuPage invariants', () {
    const sampleItem = MenuItem(
      id: 'dish-1',
      categoryId: 'c-1',
      name: 'Butter Chicken',
      description: 'Rich makhani gravy',
      price: 495,
      imageUrl: '',
    );

    const modA = SelectedModifier(
      groupId: 'g-addons',
      groupName: 'Add-Ons',
      optionId: 'opt-a',
      optionName: 'Gravy',
      priceDelta: 60,
    );
    const modB = SelectedModifier(
      groupId: 'g-addons',
      groupName: 'Add-Ons',
      optionId: 'opt-b',
      optionName: 'Butter',
      priceDelta: 40,
    );

    test('CartCubit clamps quantity <= 0 in addItem, handles large quantity, and normalizes modifiers/notes', () async {
      final cubit = CartCubit(LocalStorageCartRepository());
      addTearDown(cubit.close);

      await cubit.addItem(
        sampleItem,
        quantity: 0,
        specialInstructions: '   ',
        selectedModifiers: const [modA, modB],
      );
      expect(cubit.state.items.single.quantity, equals(1));
      expect(cubit.state.items.single.specialInstructions, isNull);

      await cubit.addItem(
        sampleItem,
        quantity: -5,
        specialInstructions: '',
        selectedModifiers: const [modB, modA],
      );
      // Safe quantity clamps -5 -> 1, merges with existing because modifiers & normalized notes match.
      expect(cubit.state.items.length, equals(1));
      expect(cubit.state.items.single.quantity, equals(2));
      expect(cubit.state.items.single.unitPrice, equals(595));
      expect(cubit.state.totalAmount, equals(1190));

      await cubit.updateQuantity(cubit.state.items.single.id, -1);
      expect(cubit.state.items, isEmpty);
    });

    test('OrderItemDto.toDomain() handles unitPrice >= modifiersDelta and unitPrice < modifiersDelta', () {
      const normalDto = OrderItemDto(
        id: 'oi-1',
        menuItemId: 'dish-1',
        itemName: 'Butter Chicken',
        unitPrice: 675,
        quantity: 2,
        selectedModifiers: [
          SelectedModifierDto(
            groupId: 'g-1',
            groupName: 'Portion',
            optionId: 'o-1',
            optionName: 'Family',
            priceDelta: 180,
          ),
        ],
      );
      final normalCart = normalDto.toDomain();
      expect(normalCart.item.price, equals(495));
      expect(normalCart.unitPrice, equals(675));
      expect(normalCart.totalPrice, equals(1350));

      const clampedDto = OrderItemDto(
        id: 'oi-2',
        menuItemId: 'dish-2',
        itemName: 'Promo Dish',
        unitPrice: 100,
        quantity: 1,
        selectedModifiers: [
          SelectedModifierDto(
            groupId: 'g-1',
            groupName: 'Portion',
            optionId: 'o-1',
            optionName: 'Family',
            priceDelta: 180,
          ),
        ],
      );
      final clampedCart = clampedDto.toDomain();
      expect(clampedCart.item.price, equals(0.0));
    });

    test('StaffConsoleCubit enforces FIFO interleaved rounds, invalid transitions, and concurrent busy guards', () async {
      final orderDs = FakeOrderRemoteDataSource();
      final staffDs = FakeStaffRemoteDataSource(orderDataSource: orderDs);
      addTearDown(staffDs.dispose);
      addTearDown(orderDs.dispose);

      final t0 = DateTime(2026, 12, 9, 12, 0, 0);
      // Table 3 has Round 1 at t0+2m and Round 2 at t0+10m
      // Table 8 has Round 1 at t0+1m and Round 2 at t0+15m
      // Table 1 has Round 1 at t0+5m
      // FIFO table order by earliest order timestamp must be: 8 (1m), 3 (2m), 1 (5m)
      staffDs.seedOrder(
        OrderDto(
          id: 'ord-3-1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '3',
          status: 'dispatched',
          totalAmount: 200,
          roundNumber: 1,
          createdAt: t0.add(const Duration(minutes: 2)),
          items: const [],
        ),
      );
      staffDs.seedOrder(
        OrderDto(
          id: 'ord-8-2',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '8',
          status: 'dispatched',
          totalAmount: 300,
          roundNumber: 2,
          createdAt: t0.add(const Duration(minutes: 15)),
          items: const [],
        ),
      );
      staffDs.seedOrder(
        OrderDto(
          id: 'ord-1-1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '1',
          status: 'served',
          totalAmount: 400,
          roundNumber: 1,
          createdAt: t0.add(const Duration(minutes: 5)),
          items: const [],
        ),
      );
      staffDs.seedOrder(
        OrderDto(
          id: 'ord-8-1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '8',
          status: 'in_preparation',
          totalAmount: 500,
          roundNumber: 1,
          createdAt: t0.add(const Duration(minutes: 1)),
          items: const [],
        ),
      );
      staffDs.seedOrder(
        OrderDto(
          id: 'ord-3-2',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tableNumber: '3',
          status: 'dispatched',
          totalAmount: 250,
          roundNumber: 2,
          createdAt: t0.add(const Duration(minutes: 10)),
          items: const [],
        ),
      );

      final cubit = StaffConsoleCubit(
        SupabaseStaffConsoleRepository(remoteDataSource: staffDs),
      );
      addTearDown(cubit.close);

      cubit.startWatching(tenantId: 'saffron-spice');
      await Future<void>.delayed(Duration.zero);

      final grouped = cubit.state.ordersGroupedByTable;
      expect(grouped.keys.toList(), equals(['8', '3', '1']));
      expect(grouped['8']!.map((o) => o.roundNumber).toList(), equals([1, 2]));
      expect(grouped['3']!.map((o) => o.roundNumber).toList(), equals([1, 2]));

      // Invalid transition in FakeStaffRemoteDataSource: dispatched -> served directly
      await expectLater(
        () => staffDs.advanceOrderStatus(orderId: 'ord-3-1', nextStatus: 'served'),
        throwsStateError,
      );

      // Invalid transition in cubit: paid -> ...
      final paidOrder = TableOrder(
        id: 'ord-paid',
        tableNumber: '1',
        items: [],
        totalAmount: 100,
        status: OrderStatus.paid,
        timestamp: DateTime(2026, 12, 9, 12, 0),
        roundNumber: 1,
      );
      expect(await cubit.advanceOrderStatus(paidOrder), isFalse);
      expect(cubit.state.errorMessage, equals('Order is already settled.'));

      // Concurrent advanceOrderStatus on same order ID is blocked by busyOrderIds
      final order31 = grouped['3']!.first;
      final f1 = cubit.advanceOrderStatus(order31);
      final f2 = cubit.advanceOrderStatus(order31);
      final results = await Future.wait([f1, f2]);
      expect(results, equals([true, false]));

      // Concurrent settleTable on same table is blocked by busySettlementTables
      final s1 = cubit.settleTable(tableNumber: '8');
      final s2 = cubit.settleTable(tableNumber: '8');
      final settleResults = await Future.wait([s1, s2]);
      expect(settleResults[0], equals(2));
      expect(settleResults[1], isNull);
    });

    test('BUG PROBE: unawaited CartCubit.bindTable races with addItem and drops newly added item', () async {
      final delayedRepo = _DelayedCartRepository();
      final cubit = CartCubit(delayedRepo);
      addTearDown(cubit.close);

      // Simulate MenuPage._showTablePromptDialog onConfirm:
      // unawaited bindTable('5') followed synchronously by addItem(sampleItem).
      final bindFuture = cubit.bindTable('5');
      await cubit.addItem(sampleItem, quantity: 1);
      await bindFuture;

      expect(
        cubit.state.items.length,
        equals(1),
        reason: 'bindTable completed after addItem and overwrote state.items with stale empty list!',
      );
    });

    testWidgets('Ordering from the root URL opens the table selector',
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

      await tester.pumpWidget(
        TableLensApp(
          initialUri: Uri.parse('https://tablelens.app/'),
          menuRepository: SupabaseMenuRepository(remoteDataSource: menuDs),
          cartRepository: LocalStorageCartRepository(),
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
      expect(find.byType(TablePromptDialogOrganism), findsOneWidget);
    });

    testWidgets('MenuPage preserves Cart and displays server error inside CartOverlayOrganism when placeOrder fails',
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

      await tester.pumpWidget(
        TableLensApp(
          initialUri: Uri.parse('https://tablelens.app/table/5'),
          menuRepository: SupabaseMenuRepository(remoteDataSource: menuDs),
          cartRepository: LocalStorageCartRepository(),
          orderRepository: SupabaseOrderRepository(remoteDataSource: orderDs),
          staffAuthRepository:
              SupabaseStaffAuthRepository(remoteDataSource: staffDs),
          staffConsoleRepository:
              SupabaseStaffConsoleRepository(remoteDataSource: staffDs),
        ),
      );
      await tester.pumpAndSettle();

      // Add Butter Chicken to cart
      await tester.tap(find.widgetWithText(FilledButton, 'Order'));
      await tester.pumpAndSettle();

      // Open cart
      await tester.tap(find.text('View Cart'));
      await tester.pumpAndSettle();
      expect(find.byType(CartOverlayOrganism), findsOneWidget);

      // Simulate dish becoming unavailable on server right before order submission
      orderDs.shouldThrowOnOrder = true;
      await tester.tap(find.text('Send to kitchen'));
      await tester.pumpAndSettle();

      // CartOverlayOrganism remains open with inline error and intact cart item
      expect(find.byType(CartOverlayOrganism), findsOneWidget);
      expect(find.text('Failed to place order'), findsOneWidget);
      expect(find.text('Old Delhi Butter Chicken'), findsWidgets);
    });
  });
}

String _decodeBytePayload(QrMatrix m) {
  final s = m.size;
  var copy1 = 0;
  for (var i = 0; i < 6; i++) {
    if (m.isDark(i, 8)) copy1 |= (1 << i);
  }
  if (m.isDark(7, 8)) copy1 |= (1 << 6);
  if (m.isDark(8, 8)) copy1 |= (1 << 7);
  if (m.isDark(8, 7)) copy1 |= (1 << 8);
  for (var i = 9; i < 15; i++) {
    if (m.isDark(8, 14 - i)) copy1 |= (1 << i);
  }
  final mask = ((copy1 ^ 0x5412) >> 10) & 0x7;

  final fn = List<bool>.filled(s * s, false);
  for (var r = 0; r < 9; r++) {
    for (var c = 0; c < 9; c++) {
      fn[r * s + c] = true;
    }
  }
  for (var r = 0; r < 9; r++) {
    for (var c = s - 8; c < s; c++) {
      fn[r * s + c] = true;
    }
  }
  for (var r = s - 8; r < s; r++) {
    for (var c = 0; c < 9; c++) {
      fn[r * s + c] = true;
    }
  }
  for (var i = 8; i < s - 8; i++) {
    fn[6 * s + i] = true;
    fn[i * s + 6] = true;
  }
  const alignmentCenters = <int, List<int>>{
    1: [],
    2: [6, 18],
    3: [6, 22],
    4: [6, 26],
    5: [6, 30],
    6: [6, 34],
    7: [6, 22, 38],
    8: [6, 24, 42],
    9: [6, 26, 46],
    10: [6, 28, 50],
  };
  for (final rc in alignmentCenters[m.version]!) {
    for (final cc in alignmentCenters[m.version]!) {
      if ((rc <= 8 && cc <= 8) ||
          (rc <= 8 && cc >= s - 8) ||
          (rc >= s - 8 && cc <= 8)) {
        continue;
      }
      for (var dr = -2; dr <= 2; dr++) {
        for (var dc = -2; dc <= 2; dc++) {
          fn[(rc + dr) * s + (cc + dc)] = true;
        }
      }
    }
  }
  if (m.version >= 7) {
    for (var i = 0; i < 6; i++) {
      for (var j = 0; j < 3; j++) {
        fn[i * s + (s - 11 + j)] = true;
        fn[(s - 11 + j) * s + i] = true;
      }
    }
  }

  final rawBits = <int>[];
  var upward = true;
  for (var rightCol = s - 1; rightCol >= 1; rightCol -= 2) {
    if (rightCol == 6) rightCol--;
    for (var step = 0; step < s; step++) {
      final r = upward ? (s - 1 - step) : step;
      for (var off = 0; off < 2; off++) {
        final c = rightCol - off;
        if (fn[r * s + c]) continue;
        final invert = switch (mask) {
          0 => (r + c) % 2 == 0,
          1 => r % 2 == 0,
          2 => c % 3 == 0,
          3 => (r + c) % 3 == 0,
          4 => ((r ~/ 2) + (c ~/ 3)) % 2 == 0,
          5 => ((r * c) % 2) + ((r * c) % 3) == 0,
          6 => (((r * c) % 2) + ((r * c) % 3)) % 2 == 0,
          7 => (((r + c) % 2) + ((r * c) % 3)) % 2 == 0,
          _ => false,
        };
        rawBits.add(m.isDark(r, c) != invert ? 1 : 0);
      }
    }
    upward = !upward;
  }

  final totalCw = rawBits.length ~/ 8;
  final codewords = Uint8List(totalCw);
  for (var i = 0; i < totalCw; i++) {
    var cw = 0;
    for (var b = 0; b < 8; b++) {
      cw = (cw << 1) | rawBits[i * 8 + b];
    }
    codewords[i] = cw;
  }

  const specs = <int, Map<QrErrorCorrectionLevel, (int, int, int, int, int)>>{
    1: {
      QrErrorCorrectionLevel.low: (1, 0, 19, 0, 7),
      QrErrorCorrectionLevel.medium: (1, 0, 16, 0, 10),
      QrErrorCorrectionLevel.quartile: (1, 0, 13, 0, 13),
      QrErrorCorrectionLevel.high: (1, 0, 9, 0, 17),
    },
    2: {
      QrErrorCorrectionLevel.low: (1, 0, 34, 0, 10),
      QrErrorCorrectionLevel.medium: (1, 0, 28, 0, 16),
      QrErrorCorrectionLevel.quartile: (1, 0, 22, 0, 22),
      QrErrorCorrectionLevel.high: (1, 0, 16, 0, 28),
    },
    3: {
      QrErrorCorrectionLevel.low: (1, 0, 55, 0, 15),
      QrErrorCorrectionLevel.medium: (1, 0, 44, 0, 26),
      QrErrorCorrectionLevel.quartile: (2, 0, 17, 0, 18),
      QrErrorCorrectionLevel.high: (2, 0, 13, 0, 22),
    },
    4: {
      QrErrorCorrectionLevel.low: (1, 0, 80, 0, 20),
      QrErrorCorrectionLevel.medium: (2, 0, 32, 0, 18),
      QrErrorCorrectionLevel.quartile: (2, 0, 24, 0, 26),
      QrErrorCorrectionLevel.high: (4, 0, 9, 0, 16),
    },
    5: {
      QrErrorCorrectionLevel.low: (1, 0, 108, 0, 26),
      QrErrorCorrectionLevel.medium: (2, 0, 43, 0, 24),
      QrErrorCorrectionLevel.quartile: (2, 2, 15, 16, 18),
      QrErrorCorrectionLevel.high: (2, 2, 11, 12, 22),
    },
    6: {
      QrErrorCorrectionLevel.low: (2, 0, 68, 0, 18),
      QrErrorCorrectionLevel.medium: (4, 0, 27, 0, 16),
      QrErrorCorrectionLevel.quartile: (4, 0, 19, 0, 24),
      QrErrorCorrectionLevel.high: (4, 0, 15, 0, 28),
    },
    7: {
      QrErrorCorrectionLevel.low: (2, 0, 78, 0, 20),
      QrErrorCorrectionLevel.medium: (4, 0, 31, 0, 18),
      QrErrorCorrectionLevel.quartile: (2, 4, 14, 15, 18),
      QrErrorCorrectionLevel.high: (4, 1, 13, 14, 26),
    },
    8: {
      QrErrorCorrectionLevel.low: (2, 0, 97, 0, 24),
      QrErrorCorrectionLevel.medium: (2, 2, 38, 39, 22),
      QrErrorCorrectionLevel.quartile: (4, 2, 18, 19, 22),
      QrErrorCorrectionLevel.high: (4, 2, 14, 15, 26),
    },
    9: {
      QrErrorCorrectionLevel.low: (2, 0, 116, 0, 30),
      QrErrorCorrectionLevel.medium: (3, 2, 36, 37, 22),
      QrErrorCorrectionLevel.quartile: (4, 4, 16, 17, 20),
      QrErrorCorrectionLevel.high: (4, 4, 12, 13, 24),
    },
    10: {
      QrErrorCorrectionLevel.low: (2, 2, 68, 69, 18),
      QrErrorCorrectionLevel.medium: (4, 1, 43, 44, 26),
      QrErrorCorrectionLevel.quartile: (6, 2, 19, 20, 24),
      QrErrorCorrectionLevel.high: (6, 2, 15, 16, 28),
    },
  };

  final (g1, g2, d1, d2, _) = specs[m.version]![m.ecLevel]!;
  final totalBlocks = g1 + g2;
  final dataBlocks = [
    for (var i = 0; i < g1; i++) Uint8List(d1),
    for (var i = 0; i < g2; i++) Uint8List(d2),
  ];
  var idx = 0;
  final maxD = g2 > 0 ? d2 : d1;
  for (var col = 0; col < maxD; col++) {
    for (var b = 0; b < totalBlocks; b++) {
      if (col < dataBlocks[b].length) {
        dataBlocks[b][col] = codewords[idx++];
      }
    }
  }

  final dataStream = <int>[];
  for (final block in dataBlocks) {
    for (final cw in block) {
      for (var bit = 7; bit >= 0; bit--) {
        dataStream.add((cw >> bit) & 1);
      }
    }
  }

  var pos = 0;
  int readBits(int count) {
    var v = 0;
    for (var i = 0; i < count; i++) {
      v = (v << 1) | dataStream[pos++];
    }
    return v;
  }

  readBits(4); // mode
  final length = readBits(m.version <= 9 ? 8 : 16);
  final outBytes = <int>[for (var i = 0; i < length; i++) readBits(8)];
  return utf8.decode(outBytes);
}
