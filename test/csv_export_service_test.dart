import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/order.dart';
import 'package:ar_menu/features/admin/services/csv_export_service.dart';
import 'package:ar_menu/features/admin/services/csv_download_adapter.dart';

void main() {
  group('CsvExportService Tests', () {
    const service = CsvExportService();

    test('generates header when order list is empty', () {
      final csv = service.generateOrdersCsv([]);
      expect(
        csv.trim(),
        equals('order_id,table_number,submitted_at,status,total_amount,item_count,items_detail'),
      );
    });

    test('formats orders adhering to specification schema', () {
      final order1 = Order(
        id: 'a9f234',
        venueId: 'v-demo',
        tableNumber: 4,
        status: OrderStatus.done,
        submittedAt: DateTime(2026, 10, 28, 14, 32, 10),
        items: const [
          OrderItemSnapshot(
            id: 'li-1',
            orderId: 'a9f234',
            dishId: 'd-1',
            dishNameSnapshot: 'Margherita Pizza',
            dishPriceSnapshot: 35000, // ₹350.00 each
            quantity: 2,
            specialRequest: 'Extra crispy crust',
          ),
          OrderItemSnapshot(
            id: 'li-2',
            orderId: 'a9f234',
            dishId: 'd-2',
            dishNameSnapshot: 'Tiramisu',
            dishPriceSnapshot: 15000, // ₹150.00 each
            quantity: 1,
          ),
        ],
      );

      final order2 = Order(
        id: '8d1b11',
        venueId: 'v-demo',
        tableNumber: 1,
        status: OrderStatus.pending,
        submittedAt: DateTime(2026, 10, 28, 14, 15, 2),
        items: const [
          OrderItemSnapshot(
            id: 'li-3',
            orderId: '8d1b11',
            dishId: 'd-3',
            dishNameSnapshot: 'Cold Brew Coffee',
            dishPriceSnapshot: 32000, // ₹320.00
            quantity: 1,
          ),
        ],
      );

      final csv = service.generateOrdersCsv([order1, order2]);
      final lines = csv.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

      expect(lines.length, equals(3));
      expect(lines[0], equals('order_id,table_number,submitted_at,status,total_amount,item_count,items_detail'));

      // Check order1
      expect(
        lines[1],
        equals('"a9f234",4,"2026-10-28 14:32:10","done",850.00,3,"2x Margherita Pizza (₹700.00); 1x Tiramisu (₹150.00)"'),
      );

      // Check order2
      expect(
        lines[2],
        equals('"8d1b11",1,"2026-10-28 14:15:02","pending",320.00,1,"1x Cold Brew Coffee (₹320.00)"'),
      );
    });

    test('escapes internal quotes in dish name or notes within items_detail', () {
      final order = Order(
        id: 'ord-quotes',
        venueId: 'v-demo',
        tableNumber: 2,
        status: OrderStatus.done,
        submittedAt: DateTime(2026, 10, 28, 12, 0, 0),
        items: const [
          OrderItemSnapshot(
            id: 'li-q1',
            orderId: 'ord-quotes',
            dishId: 'd-q1',
            dishNameSnapshot: 'Chef\'s "Special" Pasta',
            dishPriceSnapshot: 50000,
            quantity: 1,
          ),
        ],
      );

      final csv = service.generateOrdersCsv([order]);
      final lines = csv.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

      expect(lines.length, equals(2));
      expect(lines[1], contains('"1x Chef\'s ""Special"" Pasta (₹500.00)"'));
    });

    test('MemoryCsvDownloadAdapter records file downloads', () async {
      final adapter = MemoryCsvDownloadAdapter();
      expect(adapter.downloadHistory.isEmpty, isTrue);

      await adapter.downloadCsv(
        csvContent: 'col1,col2\nval1,val2',
        filename: 'orders_export.csv',
      );

      expect(adapter.downloadHistory.length, equals(1));
      expect(adapter.downloadHistory.first.filename, equals('orders_export.csv'));
      expect(adapter.downloadHistory.first.content, equals('col1,col2\nval1,val2'));
      expect(adapter.lastDownloadedContent, equals('col1,col2\nval1,val2'));
      expect(adapter.lastDownloadedFilename, equals('orders_export.csv'));
    });
  });
}
