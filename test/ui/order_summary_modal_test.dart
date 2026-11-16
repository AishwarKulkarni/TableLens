import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/table_order.dart';
import 'package:table_lens/ui/atoms/order_status_badge_atom.dart';
import 'package:table_lens/ui/organisms/order_summary_modal_organism.dart';

void main() {
  group('OrderStatusBadgeAtom', () {
    testWidgets('renders dispatched badge correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OrderStatusBadgeAtom(status: OrderStatus.dispatched),
          ),
        ),
      );

      expect(find.text('Dispatched'), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    });

    testWidgets('renders inPreparation badge correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OrderStatusBadgeAtom(status: OrderStatus.inPreparation),
          ),
        ),
      );

      expect(find.text('In Preparation'), findsOneWidget);
      expect(find.byIcon(Icons.kitchen), findsOneWidget);
    });

    testWidgets('renders served badge correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OrderStatusBadgeAtom(status: OrderStatus.served),
          ),
        ),
      );

      expect(find.text('Served'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });
  });

  group('OrderSummaryModalOrganism', () {
    final testDish = const MenuItem(
      id: 'dish-1',
      name: 'Spicy Ramen',
      description: 'Hot spicy ramen',
      price: 14.0,
      categoryId: 'c-ramen',
      imageUrl: '',
      dietaryTags: [],
      rating: 4.9,
    );

    final round1Order = TableOrder(
      id: 'ord-1',
      tableNumber: '12',
      items: [CartItem(id: 'c-1', item: testDish, quantity: 2)],
      totalAmount: 28.0,
      timestamp: DateTime.now(),
      status: OrderStatus.served,
      roundNumber: 1,
    );

    final round2Order = TableOrder(
      id: 'ord-2',
      tableNumber: '12',
      items: [CartItem(id: 'c-2', item: testDish, quantity: 1)],
      totalAmount: 14.0,
      timestamp: DateTime.now(),
      status: OrderStatus.dispatched,
      roundNumber: 2,
    );

    testWidgets('renders dispatched status and round items', (tester) async {
      var orderMoreTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderSummaryModalOrganism(
              latestOrder: round2Order,
              orderHistory: [round1Order, round2Order],
              onOrderMore: () => orderMoreTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Order Dispatched!'), findsOneWidget);
      expect(find.textContaining('Table 12'), findsWidgets);
      expect(find.text('Round 2 Items'), findsOneWidget);
      expect(find.text('1x Spicy Ramen'), findsOneWidget);
      expect(find.text('Previous Rounds This Visit'), findsOneWidget);
      expect(find.text('Round 1 (1 items)'), findsOneWidget);

      await tester.tap(find.text('Order More Items'));
      expect(orderMoreTapped, true);
    });

    testWidgets('updates header and badges when status transitions to inPreparation and served', (tester) async {
      final inPrepOrder = round2Order.copyWith(status: OrderStatus.inPreparation);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderSummaryModalOrganism(
              latestOrder: inPrepOrder,
              orderHistory: [inPrepOrder],
              onOrderMore: () {},
            ),
          ),
        ),
      );

      expect(find.text('In Preparation'), findsWidgets);
      expect(find.byIcon(Icons.kitchen), findsWidgets);

      final servedOrder = round2Order.copyWith(status: OrderStatus.served);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderSummaryModalOrganism(
              latestOrder: servedOrder,
              orderHistory: [servedOrder],
              onOrderMore: () {},
            ),
          ),
        ),
      );

      expect(find.text('Order Served!'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
    });

    testWidgets('renders Request Bill button and triggers onRequestBill callback', (tester) async {
      var requestBillTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderSummaryModalOrganism(
              latestOrder: round2Order,
              orderHistory: [round2Order],
              onOrderMore: () {},
              onRequestBill: () => requestBillTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Request Bill / Check'), findsOneWidget);
      await tester.tap(find.text('Request Bill / Check'));
      expect(requestBillTapped, true);
    });
  });
}
