import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../atoms/brand_logo_atom.dart';
import '../molecules/header_info_molecule.dart';

class HeroHeaderOrganism extends StatelessWidget {
  final RestaurantProfile? profile;
  final String restaurantName;
  final bool isSearchActive;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final VoidCallback onSearchToggle;
  final VoidCallback onEditTable;

  const HeroHeaderOrganism({
    super.key,
    this.profile,
    required this.restaurantName,
    required this.isSearchActive,
    required this.searchController,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onSearchToggle,
    required this.onEditTable,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveProfile = profile;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: onEditTable,
                child: const Icon(Icons.apps_rounded,
                    size: 26, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: isSearchActive
                      ? TextField(
                          key: const ValueKey('search'),
                          controller: searchController,
                          autofocus: true,
                          onChanged: onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Search dishes...',
                            hintStyle: const TextStyle(
                                color: AppColors.textMuted, fontSize: 15),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                onSearchClear();
                                onSearchToggle();
                              },
                            ),
                          ),
                        )
                      : Align(
                          key: const ValueKey('title'),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            restaurantName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dancingScript(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: onSearchToggle,
                child: Icon(
                  isSearchActive
                      ? Icons.search_off_rounded
                      : Icons.search_rounded,
                  size: 26,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (!isSearchActive && effectiveProfile != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  Image.network(
                    effectiveProfile.heroImageUrl,
                    key: const Key('hero-image'),
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 140,
                      color: AppColors.primaryLight,
                      child: const Center(
                        child: Icon(Icons.restaurant,
                            size: 40, color: AppColors.primary),
                      ),
                    ),
                  ),
                  Container(
                    height: 140,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    child: BrandLogoAtom(
                      key: const Key('brand-logo'),
                      imageUrl: effectiveProfile.logoUrl,
                      size: 64,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            HeaderInfoMolecule(profile: effectiveProfile),
          ],
        ],
      ),
    );
  }
}
