import 'package:flutter/material.dart';
import '../../domain/entities/menu_item.dart';

class DietaryBadgeAtom extends StatelessWidget {
  final DietaryTag tag;

  const DietaryBadgeAtom({
    super.key,
    required this.tag,
  });

  String get label {
    switch (tag) {
      case DietaryTag.vegan:
        return 'Vegan';
      case DietaryTag.vegetarian:
        return 'Vegetarian';
      case DietaryTag.nonVeg:
        return 'Non-Veg';
      case DietaryTag.glutenFree:
        return 'Gluten-Free';
      case DietaryTag.spicy:
        return 'Spicy';
      case DietaryTag.halal:
        return 'Halal';
    }
  }

  Color get color {
    switch (tag) {
      case DietaryTag.vegan:
      case DietaryTag.vegetarian:
        return const Color(0xFF2E7D32);
      case DietaryTag.nonVeg:
        return const Color(0xFFB71C1C);
      case DietaryTag.glutenFree:
        return const Color(0xFF1976D2);
      case DietaryTag.spicy:
        return const Color(0xFFD32F2F);
      case DietaryTag.halal:
        return const Color(0xFF7B1FA2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
