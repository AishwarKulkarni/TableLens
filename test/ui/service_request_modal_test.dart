import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/ui/organisms/service_request_modal_organism.dart';

void main() {
  group('ServiceRequestModalOrganism', () {
    testWidgets('renders table header, quick reason chips, and action buttons',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceRequestModalOrganism(
              tableNumber: '14',
              onCallWaiter: (_) {},
              onRequestBill: () {},
            ),
          ),
        ),
      );

      expect(find.text('Service Request'), findsOneWidget);
      expect(find.text('Table 14'), findsOneWidget);
      expect(find.text('Call Waiter'), findsWidgets);
      expect(find.text('Request Bill'), findsWidgets);
      expect(find.text('Water Refill'), findsOneWidget);
      expect(find.text('Extra Cutlery'), findsOneWidget);
      expect(find.text('Table Cleaning'), findsOneWidget);
      expect(find.text('General Assistance'), findsOneWidget);
      expect(
        find.text('Staff will bring the physical check to Table 14.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'selecting a reason chip toggles state and updates Call Waiter button label',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceRequestModalOrganism(
              tableNumber: '14',
              onCallWaiter: (_) {},
              onRequestBill: () {},
            ),
          ),
        ),
      );

      // Select Water Refill
      await tester.tap(find.text('Water Refill'));
      await tester.pump();

      expect(find.text('Call Waiter for Water Refill'), findsOneWidget);

      // Select Extra Cutlery
      await tester.tap(find.text('Extra Cutlery'));
      await tester.pump();

      expect(find.text('Call Waiter for Extra Cutlery'), findsOneWidget);

      // Tap Extra Cutlery again to deselect
      await tester.tap(find.text('Extra Cutlery'));
      await tester.pump();

      expect(find.text('Call Waiter'), findsWidgets);
    });

    testWidgets(
        'submitting Call Waiter triggers callback and renders visual success feedback',
        (tester) async {
      String? submittedReason;
      var closed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceRequestModalOrganism(
              tableNumber: '7',
              onCallWaiter: (reason) => submittedReason = reason,
              onRequestBill: () {},
              onClose: () => closed = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Table Cleaning'));
      await tester.pump();

      await tester.tap(find.text('Call Waiter for Table Cleaning'));
      await tester.pump();

      expect(submittedReason, 'Table Cleaning');
      expect(find.text('Request Sent!'), findsOneWidget);
      expect(
        find.textContaining('Waiter notified for Table 7 (Table Cleaning)'),
        findsOneWidget,
      );

      // Tap Done button
      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(closed, true);

      await tester.pump(const Duration(milliseconds: 1500));
    });

    testWidgets(
        'submitting Call Waiter without selecting chip triggers callback with null reason',
        (tester) async {
      String? submittedReason = 'initial';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceRequestModalOrganism(
              tableNumber: '7',
              onCallWaiter: (reason) => submittedReason = reason,
              onRequestBill: () {},
            ),
          ),
        ),
      );

      // Tap direct Call Waiter button
      await tester.tap(find.widgetWithText(ElevatedButton, 'Call Waiter'));
      await tester.pump();

      expect(submittedReason, isNull);
      expect(find.text('Request Sent!'), findsOneWidget);
      expect(
        find.textContaining('Waiter notified for Table 7'),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 1500));
    });

    testWidgets(
        'submitting Request Bill triggers onRequestBill and renders visual success feedback',
        (tester) async {
      var billRequested = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceRequestModalOrganism(
              tableNumber: '9',
              initialRequestBill: true,
              onCallWaiter: (_) {},
              onRequestBill: () => billRequested = true,
            ),
          ),
        ),
      );

      await tester.tap(find.widgetWithText(OutlinedButton, 'Request Bill'));
      await tester.pump();

      expect(billRequested, true);
      expect(find.text('Request Sent!'), findsOneWidget);
      expect(
        find.textContaining('Bill request sent for Table 9'),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 1500));
    });

    testWidgets('tapping close icon triggers onClose callback', (tester) async {
      var closed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceRequestModalOrganism(
              tableNumber: '1',
              onCallWaiter: (_) {},
              onRequestBill: () {},
              onClose: () => closed = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();

      expect(closed, true);
    });

    testWidgets(
        'renders active table requests, supports cancellation, and surfaces async error state',
        (tester) async {
      String? cancelledId;
      final activeReq = ServiceRequest(
        id: 'req-42',
        tableNumber: '5',
        type: ServiceRequestType.callWaiter,
        requestedAt: DateTime.now(),
        reason: 'Water Refill',
        status: ServiceRequestStatus.pending,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceRequestModalOrganism(
              tableNumber: '5',
              activeRequests: [activeReq],
              onCancelRequest: (id) => cancelledId = id,
              onCallWaiter: (_) {},
              onRequestBill: () {},
              onCallWaiterAsync: (_) async => false,
              errorMessage: 'Network unavailable',
            ),
          ),
        ),
      );

      expect(find.text('Active Table Requests'), findsOneWidget);
      expect(find.text('Waiter: Water Refill'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Network unavailable'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(cancelledId, 'req-42');

      await tester.tap(find.widgetWithText(ElevatedButton, 'Call Waiter'));
      await tester.pump();
      expect(find.text('Request Sent!'), findsNothing);
      expect(find.text('Network unavailable'), findsOneWidget);
    });
  });
}
