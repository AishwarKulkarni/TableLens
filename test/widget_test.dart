import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/main.dart';

void main() {
  testWidgets('Renders Kitchen 14 menu smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TableLensApp());
    await tester.pumpAndSettle();

    expect(find.text('Kitchen 14'), findsOneWidget);
    expect(find.text('Salmiya, Hawali, Kuwait'), findsOneWidget);
  });
}
