import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/tablelens_app.dart';

void main() {
  testWidgets('TableLensApp root smoke test', (WidgetTester tester) async {
    final gateway = FakeTableLensGateway();

    await tester.pumpWidget(TableLensApp(gateway: gateway));
    await tester.pumpAndSettle();

    // Default route for unauthenticated visitor is login
    expect(find.text('TableLens — Venue Login'), findsOneWidget);
  });
}
