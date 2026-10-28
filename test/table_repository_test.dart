import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';

void main() {
  group('Seam 1: TableRepository & RestaurantTable Domain Tests', () {
    late FakeTableLensGateway gateway;

    setUp(() {
      gateway = FakeTableLensGateway();
    });

    test('initializes with default seed tables for demo venue', () async {
      final tables = await gateway.tableRepository.getTables('v-demo-kitchen');
      expect(tables, isNotEmpty);
      expect(tables.length, greaterThanOrEqualTo(3));
      // Tables should be sorted ascending by tableNumber
      expect(tables.map((t) => t.tableNumber).toList(), [1, 2, 3]);
    });

    test('getNextTableNumber returns 1 for empty venue and MAX+1 for populated venue', () async {
      final nextDemo = await gateway.tableRepository.getNextTableNumber('v-demo-kitchen');
      expect(nextDemo, 4);

      final nextEmpty = await gateway.tableRepository.getNextTableNumber('v-empty-venue');
      expect(nextEmpty, 1);
    });

    test('createTable successfully adds a new table with valid number', () async {
      final newTable = await gateway.tableRepository.createTable(
        venueId: 'v-demo-kitchen',
        tableNumber: 4,
      );

      expect(newTable.venueId, 'v-demo-kitchen');
      expect(newTable.tableNumber, 4);
      expect(newTable.id, isNotEmpty);

      final tables = await gateway.tableRepository.getTables('v-demo-kitchen');
      expect(tables.map((t) => t.tableNumber).toList(), [1, 2, 3, 4]);
    });

    test('createTable rejects table number less than 1', () async {
      expect(
        () => gateway.tableRepository.createTable(
          venueId: 'v-demo-kitchen',
          tableNumber: 0,
        ),
        throwsArgumentError,
      );

      expect(
        () => gateway.tableRepository.createTable(
          venueId: 'v-demo-kitchen',
          tableNumber: -5,
        ),
        throwsArgumentError,
      );
    });

    test('createTable rejects duplicate table number in the same venue', () async {
      expect(
        () => gateway.tableRepository.createTable(
          venueId: 'v-demo-kitchen',
          tableNumber: 1, // already exists
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('hasOrderHistory returns true when table has orders and false when it does not', () async {
      final tables = await gateway.tableRepository.getTables('v-demo-kitchen');
      final table1 = tables.firstWhere((t) => t.tableNumber == 1);
      final table3 = tables.firstWhere((t) => t.tableNumber == 3);

      // In seed data, table 1 has an order, while table 3 is empty
      final hasOrders1 = await gateway.tableRepository.hasOrderHistory(table1.id);
      expect(hasOrders1, isTrue);

      final hasOrders3 = await gateway.tableRepository.hasOrderHistory(table3.id);
      expect(hasOrders3, isFalse);
    });

    test('deleteTable safely deletes unused table with 0 orders', () async {
      final tables = await gateway.tableRepository.getTables('v-demo-kitchen');
      final table3 = tables.firstWhere((t) => t.tableNumber == 3);

      await gateway.tableRepository.deleteTable(table3.id);

      final updatedTables = await gateway.tableRepository.getTables('v-demo-kitchen');
      expect(updatedTables.any((t) => t.id == table3.id), isFalse);
      expect(updatedTables.map((t) => t.tableNumber).toList(), [1, 2]);
    });

    test('deleteTable throws StateError (ON DELETE RESTRICT) when table has historical orders', () async {
      final tables = await gateway.tableRepository.getTables('v-demo-kitchen');
      final table1 = tables.firstWhere((t) => t.tableNumber == 1);

      expect(
        () => gateway.tableRepository.deleteTable(table1.id),
        throwsA(isA<StateError>()),
      );
    });
  });
}
