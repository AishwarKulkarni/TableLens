import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/restaurant_profile.dart';

class HeaderInfoMolecule extends StatelessWidget {
  final RestaurantProfile profile;
  final double titleSize;

  const HeaderInfoMolecule({
    super.key,
    required this.profile,
    required this.titleSize,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          profile.name,
          style: GoogleFonts.playfairDisplay(
            fontSize: titleSize,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        if (profile.location.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            profile.location,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFFFFE9D6),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
