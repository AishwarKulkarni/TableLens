import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/core/routing/tenant_url_resolver.dart';
import 'package:table_lens/domain/entities/restaurant_profile.dart';
import 'package:table_lens/ui/molecules/qr_table_card_molecule.dart';
import 'package:table_lens/ui/organisms/table_qr_generator_organism.dart';

void main() {
  const profile = RestaurantProfile(
    id: '11111111-1111-4111-8111-000000000001',
    name: 'Saffron & Spice - Indian Kitchen & Tandoor',
    location: 'Indiranagar, Bengaluru, India',
    logoUrl: '',
    heroImageUrl: '',
  );

  testWidgets(
      'TableQrGeneratorOrganism previews numeric range and custom labels and exports valid HTML+SVG',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? printedHtml;
    String? downloadedFilename;
    String? downloadedHtml;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TableQrGeneratorOrganism(
            profile: profile,
            tenantSlug: 'saffron-spice',
            initialBaseUrl: 'https://tablelens.app',
            onPrintHtml: (html) async {
              printedHtml = html;
            },
            onDownloadHtml: (filename, html) async {
              downloadedFilename = filename;
              downloadedHtml = html;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Update range to 1..3
    await tester.enterText(
      find.byKey(const Key('qr-start-table-field')),
      '1',
    );
    await tester.enterText(
      find.byKey(const Key('qr-end-table-field')),
      '3',
    );
    await tester.pumpAndSettle();

    expect(find.byType(QrTableCardMolecule), findsNWidgets(3));
    expect(find.text('Table 1'), findsOneWidget);
    expect(find.text('Table 2'), findsOneWidget);
    expect(find.text('Table 3'), findsOneWidget);
    expect(
      find.text('Saffron & Spice - Indian Kitchen & Tandoor'),
      findsNWidgets(3),
    );
    expect(find.text('https://tablelens.app/table/1'), findsOneWidget);

    // Verify generated URL resolves via TenantUrlResolver
    final resolved = TenantUrlResolver.resolve(
      Uri.parse('https://tablelens.app/table/2'),
    );
    expect(resolved.routeType, AppRouteType.menu);
    expect(resolved.tenantId, 'saffron-spice');
    expect(resolved.tableNumber, '2');

    // Print action produces printable HTML with SVG
    await tester.tap(find.byKey(const Key('qr-print-button')));
    await tester.pumpAndSettle();

    expect(printedHtml, isNotNull);
    expect(printedHtml, contains('<svg '));
    expect(printedHtml, contains('Table 1'));
    expect(printedHtml, contains('Table 3'));
    expect(printedHtml, contains('https://tablelens.app/table/2'));
    expect(
      printedHtml,
      contains('Saffron &amp; Spice - Indian Kitchen &amp; Tandoor'),
    );

    // Switch to custom labels mode
    await tester.tap(find.byKey(const Key('qr-mode-custom')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('qr-custom-labels-field')),
      'A1, Patio-2',
    );
    await tester.pumpAndSettle();

    expect(find.byType(QrTableCardMolecule), findsNWidgets(2));
    expect(find.text('Table A1'), findsOneWidget);
    expect(find.text('Table Patio-2'), findsOneWidget);
    expect(find.text('https://tablelens.app/table/A1'), findsOneWidget);
    expect(find.text('https://tablelens.app/table/Patio-2'), findsOneWidget);

    // Download action produces HTML file
    await tester.tap(find.byKey(const Key('qr-download-button')));
    await tester.pumpAndSettle();

    expect(downloadedFilename, 'saffron-spice-table-qr-sheet.html');
    expect(downloadedHtml, contains('Table A1'));
    expect(downloadedHtml, contains('Table Patio-2'));
    expect(downloadedHtml, contains('<svg '));
  });

  testWidgets(
      'TableQrGeneratorOrganism shows validation error and disables export when range is invalid',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TableQrGeneratorOrganism(
            profile: profile,
            initialBaseUrl: 'https://tablelens.app',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('qr-start-table-field')),
      '10',
    );
    await tester.enterText(
      find.byKey(const Key('qr-end-table-field')),
      '5',
    );
    await tester.pumpAndSettle();

    expect(find.byType(QrTableCardMolecule), findsNothing);
    expect(
      find.text(
        'End table must be greater than or equal to start table (min 1).',
      ),
      findsOneWidget,
    );

    final printBtn = tester.widget<ElevatedButton>(
      find.byKey(const Key('qr-print-button')),
    );
    expect(printBtn.onPressed, isNull);
  });
}
