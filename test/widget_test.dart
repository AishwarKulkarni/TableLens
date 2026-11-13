import 'package:flutter_test/flutter_test.dart';
<<<<<<< HEAD
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/tablelens_app.dart';

void main() {
  testWidgets('TableLensApp root smoke test', (WidgetTester tester) async {
    final gateway = FakeTableLensGateway();

    await tester.pumpWidget(TableLensApp(gateway: gateway));
    await tester.pumpAndSettle();

    // Default route for unauthenticated visitor is login
    expect(find.text('TableLens — Venue Login'), findsOneWidget);
=======
import 'package:table_lens/main.dart';

void main() {
  testWidgets('Renders Kitchen 14 menu smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TableLensApp());
    await tester.pumpAndSettle();

    expect(find.text('Kitchen 14'), findsOneWidget);
    expect(find.text('Salmiya, Hawali, Kuwait'), findsOneWidget);
>>>>>>> a9b5120 (Changed App Name)
  });
}
