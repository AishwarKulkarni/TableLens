/// Named grouping of Dishes within a Venue's menu.
class MenuCategory {
  final String id;
  final String venueId;
  final String name;
  final int sortOrder;

  const MenuCategory({
    required this.id,
    required this.venueId,
    required this.name,
    required this.sortOrder,
  });

  MenuCategory copyWith({
    String? id,
    String? venueId,
    String? name,
    int? sortOrder,
  }) {
    return MenuCategory(
      id: id ?? this.id,
      venueId: venueId ?? this.venueId,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

