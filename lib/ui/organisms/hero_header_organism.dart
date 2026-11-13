import 'package:flutter/material.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../atoms/brand_logo_atom.dart';
import '../atoms/circle_button_atom.dart';
import '../molecules/header_info_molecule.dart';
import '../molecules/table_badge_molecule.dart';

class HeaderCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 35);
    final controlPoint = Offset(size.width / 2, size.height + 15);
    final endPoint = Offset(size.width, size.height - 35);
    path.quadraticBezierTo(controlPoint.dx, controlPoint.dy, endPoint.dx, endPoint.dy);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class HeroHeaderOrganism extends StatelessWidget {
  final RestaurantProfile profile;
  final String tableNumber;
  final VoidCallback onCallWaiter;
  final VoidCallback onEditTable;

  const HeroHeaderOrganism({
    super.key,
    required this.profile,
    required this.tableNumber,
    required this.onCallWaiter,
    required this.onEditTable,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            ClipPath(
              clipper: HeaderCurveClipper(),
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      profile.heroImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.4),
                            Colors.transparent,
                            AppColors.primary.withValues(alpha: 0.35),
                          ],
                        ),
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleButtonAtom.header(
                              icon: Icons.chevron_left_rounded,
                              onTap: () {},
                            ),
                            Row(
                              children: [
                                Tooltip(
                                  message: 'Call Waiter',
                                  child: CircleButtonAtom.header(
                                    icon: Icons.room_service_outlined,
                                    onTap: onCallWaiter,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                CircleButtonAtom.header(
                                  icon: Icons.star_border_rounded,
                                  onTap: () {},
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: -32,
              child: BrandLogoAtom(
                imageUrl: profile.logoUrl,
                size: 68,
              ),
            ),
          ],
        ),
        const SizedBox(height: 38),
        HeaderInfoMolecule(profile: profile),
        const SizedBox(height: 8),
        TableBadgeMolecule(
          tableNumber: tableNumber,
          onTap: onEditTable,
        ),
      ],
    );
  }
}
