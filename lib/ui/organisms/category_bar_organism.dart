import 'package:flutter/material.dart';
import '../../domain/entities/menu_category.dart';
import '../molecules/category_pill_molecule.dart';

class CategoryBarOrganism extends StatelessWidget {
  final List<MenuCategory> categories;
  final String? selectedCategoryId;
  final ValueChanged<String> onSelectCategory;

  const CategoryBarOrganism({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelectCategory,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category.id == selectedCategoryId;
          return CategoryPillMolecule(
            label: category.name,
            isSelected: isSelected,
            onTap: () => onSelectCategory(category.id),
          );
        },
      ),
    );
  }
}
