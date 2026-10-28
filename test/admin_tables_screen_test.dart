import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/user_session.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/presentation/screens/admin/admin_tables_screen.dart';
import 'package:ar_menu/core/presentation/tablelens_gateway_scope.dart';
import 'package:ar_menu/core/services/external_link_launcher.dart';
import 'package:ar_menu/features/tables/services/file_download_adapter.dart';

class MockFileDownloadAdapter implements FileDownloadAdapter {
  String? downloadedFilename;
  String? downloadedMimeType;
  List<int>? downloadedBytes;
  int downloadCallCount = 0;

  @override
  Future<void> downloadFile({
    required List<int> bytes,
    required String filename,
    required String mimeType,
  }) async {
    downloadedBytes = bytes;
    downloadedFilename = filename;
    downloadedMimeType = mimeType;
    downloadCallCount++;
  }
}

class MockExternalLinkLauncher implements ExternalLinkLauncher {
  String? launchedUrl;
  int launchCallCount = 0;

  @override
  Future<void> launchUrl(String url) async {
    launchedUrl = url;
    launchCallCount++;
  }
}

Widget createTestableAdminTablesScreen({
  required FakeTableLensGateway gateway,
  required MockFileDownloadAdapter downloadAdapter,
  required MockExternalLinkLauncher linkLauncher,
}) {
  return MaterialApp(
    home: TableLensGatewayScope(
      gateway: gateway,
      child: AdminTablesScreen(
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ),
    ),
  );
}

void setupDesktopViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Seam 3: Admin Tables & QR Management UI Tests', () {
    late FakeTableLensGateway gateway;
    late MockFileDownloadAdapter downloadAdapter;
    late MockExternalLinkLauncher linkLauncher;

    setUp(() {
      downloadAdapter = MockFileDownloadAdapter();
      linkLauncher = MockExternalLinkLauncher();
      gateway = FakeTableLensGateway(
        initialUser: const UserSession(
          id: 'user-demo-owner',
          email: 'owner@demokitchen.com',
          venueId: 'v-demo-kitchen',
        ),
      );
    });

    testWidgets('renders table cards for all existing tables with badge, QR canvas, and canonical URL', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      expect(find.text('TABLE 1'), findsOneWidget);
      expect(find.text('TABLE 2'), findsOneWidget);
      expect(find.text('TABLE 3'), findsOneWidget);

      expect(find.textContaining('demo-kitchen/table/1'), findsOneWidget);
      expect(find.textContaining('demo-kitchen/table/2'), findsOneWidget);
      expect(find.textContaining('demo-kitchen/table/3'), findsOneWidget);
    });

    testWidgets('header renders "+ Add Table" and "Export All QRs (PDF)" buttons', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Add Table'), findsOneWidget);
      expect(find.text('Export All QRs (PDF)'), findsOneWidget);
    });

    testWidgets('tapping "+ Add Table" opens dialog pre-populated with MAX+1 and creates table', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Table'));
      await tester.pumpAndSettle();

      // Dialog is open
      expect(find.text('Add New Table'), findsOneWidget);
      // Pre-populated with 4 (since 1, 2, 3 exist)
      final textField = find.widgetWithText(TextFormField, '4');
      expect(textField, findsOneWidget);

      // Confirm dialog
      await tester.tap(find.text('Create Table'));
      await tester.pumpAndSettle();

      // Now TABLE 4 should be rendered in the grid
      expect(find.text('TABLE 4'), findsOneWidget);
    });

    testWidgets('add table dialog validates against duplicate table numbers and values < 1', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Table'));
      await tester.pumpAndSettle();

      // Type 1 (which already exists)
      final inputFinder = find.byType(TextFormField);
      await tester.enterText(inputFinder, '1');
      await tester.tap(find.text('Create Table'));
      await tester.pumpAndSettle();

      expect(find.text('Table 1 already exists'), findsOneWidget);

      // Type 0 (invalid)
      await tester.enterText(inputFinder, '0');
      await tester.tap(find.text('Create Table'));
      await tester.pumpAndSettle();

      expect(find.text('Table number must be at least 1'), findsOneWidget);

      // Cancel dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('table deletion guard disables delete for table with orders and allows for 0 orders', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      // Table 1 has orders, so its delete icon button should be disabled (tooltip: Cannot delete table with order history)
      final table1Card = find.ancestor(
        of: find.text('TABLE 1'),
        matching: find.byType(Container),
      ).first;

      final deleteIcon1 = find.descendant(
        of: table1Card,
        matching: find.widgetWithIcon(IconButton, Icons.delete_outline),
      );
      expect(deleteIcon1, findsOneWidget);

      final iconButton1 = tester.widget<IconButton>(deleteIcon1);
      expect(iconButton1.onPressed, isNull); // disabled!
      expect(iconButton1.tooltip, 'Cannot delete table with order history');

      // Table 3 has 0 orders, so its delete button should be enabled
      final table3Card = find.ancestor(
        of: find.text('TABLE 3'),
        matching: find.byType(Container),
      ).first;

      final deleteIcon3 = find.descendant(
        of: table3Card,
        matching: find.widgetWithIcon(IconButton, Icons.delete_outline),
      );
      expect(deleteIcon3, findsOneWidget);

      final iconButton3 = tester.widget<IconButton>(deleteIcon3);
      expect(iconButton3.onPressed, isNotNull); // enabled!

      // Tap delete on Table 3
      await tester.tap(deleteIcon3);
      await tester.pumpAndSettle();

      // Confirmation dialog opens
      expect(find.textContaining('Delete Table 3'), findsOneWidget);

      // Tap confirm delete
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      // Table 3 should now be removed from the UI
      expect(find.text('TABLE 3'), findsNothing);
    });

    testWidgets('tapping "Download Standee PNG" triggers single standee PNG download', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      final downloadPngButtons = find.text('Download Standee PNG (300 DPI)');
      expect(downloadPngButtons, findsWidgets);

      await tester.tap(downloadPngButtons.first);
      await tester.pumpAndSettle();

      expect(downloadAdapter.downloadCallCount, 1);
      expect(downloadAdapter.downloadedFilename, 'tablelens_demo-kitchen_table_1_qr.png');
      expect(downloadAdapter.downloadedMimeType, 'image/png');
    });

    testWidgets('tapping "Export All QRs (PDF)" triggers batch PDF download', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Export All QRs (PDF)'));
      await tester.pumpAndSettle();

      expect(downloadAdapter.downloadCallCount, 1);
      expect(downloadAdapter.downloadedFilename, 'tablelens_demo-kitchen_all_tables_qr.pdf');
      expect(downloadAdapter.downloadedMimeType, 'application/pdf');
    });

    testWidgets('tapping "View Live Menu" calls link launcher with canonical URL', (tester) async {
      setupDesktopViewport(tester);
      await tester.pumpWidget(createTestableAdminTablesScreen(
        gateway: gateway,
        downloadAdapter: downloadAdapter,
        linkLauncher: linkLauncher,
      ));
      await tester.pumpAndSettle();

      final viewLiveMenuButtons = find.text('View Live Menu');
      expect(viewLiveMenuButtons, findsWidgets);

      await tester.tap(viewLiveMenuButtons.first);
      await tester.pumpAndSettle();

      expect(linkLauncher.launchCallCount, 1);
      expect(linkLauncher.launchedUrl, 'https://tablelens.app/v/demo-kitchen/table/1');
    });
  });
}

