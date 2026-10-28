/// Domain entity representing a physical dining table mapped to a QR code.
class RestaurantTable {
  final String id;
  final String venueId;
  final int tableNumber;
  final DateTime createdAt;

  const RestaurantTable({
    required this.id,
    required this.venueId,
    required this.tableNumber,
    required this.createdAt,
  });

  RestaurantTable copyWith({
    String? id,
    String? venueId,
    int? tableNumber,
    DateTime? createdAt,
  }) {
    return RestaurantTable(
      id: id ?? this.id,
      venueId: venueId ?? this.venueId,
      tableNumber: tableNumber ?? this.tableNumber,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RestaurantTable &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          venueId == other.venueId &&
          tableNumber == other.tableNumber;

  @override
  int get hashCode => id.hashCode ^ venueId.hashCode ^ tableNumber.hashCode;

  @override
  String toString() => 'RestaurantTable(id: $id, venueId: $venueId, tableNumber: $tableNumber)';
}

