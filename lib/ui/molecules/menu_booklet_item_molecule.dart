import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/dietary_badge_atom.dart';
import '../atoms/price_tag_atom.dart';

class MenuBookletItemMolecule extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onAdd;

  const MenuBookletItemMolecule({
    super.key,
    required this.item,
    required this.onAdd,
  });

  static const _photoPlaceholder = ColoredBox(
    color: AppColors.menuCanvas,
    child: Center(
      child: HugeIcon(
        icon: HugeIcons.strokeRoundedRestaurant01,
        color: AppColors.menuMuted,
        size: 24,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final photoSize = (constraints.maxWidth * 0.28).clamp(72.0, 114.0);
        return Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: GoogleFonts.fraunces(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.menuInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        PriceTagAtom(
                          price: item.price,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.menuAccent,
                          ),
                        ),
                        if (item.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.menuMuted,
                              height: 1.4,
                            ),
                          ),
                        ],
                        if (item.dietaryTags.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final tag in item.dietaryTags)
                                DietaryBadgeAtom(tag: tag),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox.square(
                      dimension: photoSize,
                      child: item.imageUrl.trim().isEmpty
                          ? _photoPlaceholder
                          : Image.network(
                              item.imageUrl,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) => _photoPlaceholder,
                            ),
                    ),
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              top: 14,
              end: 0,
              height: photoSize,
              child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: IconButton(
                  tooltip: 'Add to Cart',
                  onPressed: onAdd,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.menuSurface,
                    foregroundColor: AppColors.menuInk,
                    side: const BorderSide(color: AppColors.menuBorder),
                  ),
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedAdd01,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
