import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../atoms/brand_logo_atom.dart';
import '../molecules/header_info_molecule.dart';

class HeroHeaderOrganism extends StatelessWidget {
  final RestaurantProfile profile;
  final String tableNumber;
  final bool isDesktop;
  final bool isSearchActive;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final VoidCallback onSearchToggle;
  final VoidCallback onEditTable;

  const HeroHeaderOrganism({
    super.key,
    required this.profile,
    required this.tableNumber,
    required this.isDesktop,
    required this.isSearchActive,
    required this.searchController,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onSearchToggle,
    required this.onEditTable,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.network(
            profile.heroImageUrl,
            key: const Key('hero-image'),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: AppColors.menuInk),
            excludeFromSemantics: true,
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.36, 1],
                colors: [
                  Color(0x9C1B110C),
                  Color(0x251B110C),
                  Color(0xF21B110C),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isSearchActive)
                      TextField(
                        controller: searchController,
                        autofocus: true,
                        onChanged: onSearchChanged,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search dishes...',
                          prefixIcon: const HugeIcon(
                            icon: HugeIcons.strokeRoundedSearch01,
                          ),
                          filled: true,
                          fillColor: AppColors.menuSurface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: IconButton(
                            tooltip: 'Close search',
                            icon: const HugeIcon(
                              icon: HugeIcons.strokeRoundedCancel01,
                            ),
                            onPressed: () {
                              onSearchClear();
                              onSearchToggle();
                            },
                          ),
                        ),
                      )
                    else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: const Color(0xCC302019),
                            ),
                            onPressed: onEditTable,
                            icon: const HugeIcon(
                              icon: HugeIcons.strokeRoundedTableRound,
                            ),
                            label: Text(
                              tableNumber.isEmpty
                                  ? 'Set table'
                                  : 'Table $tableNumber',
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Search dishes',
                            style: IconButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: const Color(0xCC302019),
                            ),
                            onPressed: onSearchToggle,
                            icon: const HugeIcon(
                              icon: HugeIcons.strokeRoundedSearch01,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isDesktop ? 92 : 128),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          BrandLogoAtom(
                            key: const Key('brand-logo'),
                            imageUrl: profile.logoUrl,
                            size: isDesktop ? 62 : 54,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: HeaderInfoMolecule(
                              profile: profile,
                              titleSize: isDesktop ? 39 : 27,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
