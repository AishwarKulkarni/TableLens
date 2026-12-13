import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/restaurant_profile.dart';
import '../atoms/brand_logo_atom.dart';

class DishFeedHeaderMolecule extends StatelessWidget {
  final RestaurantProfile profile;
  final String tableNumber;
  final VoidCallback onEditTable;

  const DishFeedHeaderMolecule({
    super.key,
    required this.profile,
    required this.tableNumber,
    required this.onEditTable,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xDB20140E), Color(0xB320140E), Colors.transparent],
          stops: [0, 0.75, 1],
        ),
      ),
      child: SafeArea(
        bottom: false,
        minimum: const EdgeInsets.fromLTRB(12, 8, 4, 24),
        child: Row(
          children: [
            BrandLogoAtom(imageUrl: profile.logoUrl, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  if (profile.location.isNotEmpty)
                    Text(
                      profile.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                ],
              ),
            ),
            Tooltip(
              message: tableNumber.isEmpty
                  ? 'Select table'
                  : 'Change table $tableNumber',
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 122),
                child: TextButton(
                  onPressed: onEditTable,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const HugeIcon(icon: HugeIcons.strokeRoundedTableRound),
                      if (tableNumber.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            tableNumber,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
