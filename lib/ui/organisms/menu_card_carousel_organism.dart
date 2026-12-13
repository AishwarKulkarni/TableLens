import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/price_tag_atom.dart';
import '../molecules/carousel_card_action_molecule.dart';

class MenuCardCarouselOrganism extends StatelessWidget {
  final List<MenuItem> items;
  final Function(MenuItem) onDetails;
  final Function(MenuItem) onAddItem;

  const MenuCardCarouselOrganism({
    super.key,
    required this.items,
    required this.onDetails,
    required this.onAddItem,
  });

  @override
  Widget build(BuildContext context) {
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final cardWidth = (viewportWidth.clamp(0.0, 480.0) - 60)
        .clamp(0.0, 320.0)
        .toDouble();
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'No dishes found in this category.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ),
      );
    }

    return SizedBox(
      height: 300,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final item = items[index];
          return _CarouselCard(
            item: item,
            width: cardWidth,
            onDetails: () => onDetails(item),
            onAdd: () => onAddItem(item),
          );
        },
      ),
    );
  }
}

class _CarouselCard extends StatelessWidget {
  final MenuItem item;
  final double width;
  final VoidCallback onDetails;
  final VoidCallback onAdd;

  const _CarouselCard({
    required this.item,
    required this.width,
    required this.onDetails,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                item.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppColors.menuBorder,
                  child: const HugeIcon(
                    icon: HugeIcons.strokeRoundedRestaurant01,
                    color: AppColors.menuAccent,
                    size: 48,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 170,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [const Color(0xF225160F), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 54,
                left: 14,
                right: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    PriceTagAtom(
                      price: item.price,
                      style: const TextStyle(
                        color: Color(0xFFFFE9D6),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 12,
                left: 14,
                right: 14,
                child: CarouselCardActionMolecule(
                  onDetails: onDetails,
                  onAdd: onAdd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
