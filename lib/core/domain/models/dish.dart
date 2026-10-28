/// Individual item on a Venue's Menu.
class Dish {
  final String id;
  final String venueId;
  final String categoryId;
  final String name;
  final String description;
  final int priceInPaise;
  final bool isAvailable;
  final String? modelGlbPath;
  final String? modelUsdzPath;
  final String? photoPath;
  final int sortOrder;

  const Dish({
    required this.id,
    required this.venueId,
    required this.categoryId,
    required this.name,
    this.description = '',
    required this.priceInPaise,
    this.isAvailable = true,
    this.modelGlbPath,
    this.modelUsdzPath,
    this.photoPath,
    this.sortOrder = 10,
  });

  Dish copyWith({
    String? id,
    String? venueId,
    String? categoryId,
    String? name,
    String? description,
    int? priceInPaise,
    bool? isAvailable,
    String? modelGlbPath,
    String? modelUsdzPath,
    String? photoPath,
    int? sortOrder,
  }) {
    return Dish(
      id: id ?? this.id,
      venueId: venueId ?? this.venueId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      priceInPaise: priceInPaise ?? this.priceInPaise,
      isAvailable: isAvailable ?? this.isAvailable,
      modelGlbPath: modelGlbPath ?? this.modelGlbPath,
      modelUsdzPath: modelUsdzPath ?? this.modelUsdzPath,
      photoPath: photoPath ?? this.photoPath,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

