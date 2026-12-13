import 'package:equatable/equatable.dart';

import 'dish_modifier.dart';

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
  final List<ModifierGroup> modifierGroups;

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
    this.modifierGroups = const [],
  });

  bool get hasRequiredModifiers => modifierGroups.any((g) => g.isRequired);

  bool get hasUnresolvedRequiredModifiers => modifierGroups.any(
        (g) =>
            g.isRequired &&
            (g.defaultOptions.isEmpty ||
                g.defaultOptions.length < g.minSelections),
      );

  List<SelectedModifier> get defaultSelectedModifiers {
    final defaults = <SelectedModifier>[];
    for (final group in modifierGroups) {
      for (final option in group.defaultOptions) {
        defaults.add(
          SelectedModifier(
            groupId: group.id,
            groupName: group.name,
            optionId: option.id,
            optionName: option.name,
            priceDelta: option.priceDelta,
          ),
        );
      }
    }
    return defaults;
  }

  @override
  List<Object?> get props => [
        id,
        categoryId,
        name,
        description,
        price,
        imageUrl,
        dietaryTags,
        isAvailable,
        rating,
        modifierGroups,
      ];
}
