import 'package:equatable/equatable.dart';

enum DietaryTag { vegan, vegetarian, nonVeg, glutenFree, spicy, halal }

class MenuItem extends Equatable {
  final String id;
  final String categoryId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final List<DietaryTag> dietaryTags;
  final bool isAvailable;
  final double? rating;

  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    this.dietaryTags = const [],
    this.isAvailable = true,
    this.rating,
  });

  @override
  List<Object?> get props => [
        id, categoryId, name, description, price,
        imageUrl, dietaryTags, isAvailable, rating,
      ];
}
