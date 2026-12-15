import 'package:flutter/material.dart';
import '../../core/qr/qr_encoder.dart';
import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';
import '../atoms/brand_logo_atom.dart';
import '../atoms/qr_code_atom.dart';

class QrTableCardMolecule extends StatelessWidget {
  final RestaurantProfile profile;
  final String tableLabel;
  final String url;
  final QrMatrix matrix;
  final double qrSize;

  const QrTableCardMolecule({
    super.key,
    required this.profile,
    required this.tableLabel,
    required this.url,
    required this.matrix,
    this.qrSize = 152,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.menuSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.menuBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.menuInk.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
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
                        fontFamily: AppTypography.headingFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.menuInk,
                      ),
                    ),
                    if (profile.location.isNotEmpty)
                      Text(
                        profile.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.menuMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.menuAccentLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.menuAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              'Table $tableLabel',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.menuAccent,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.menuBorder),
            ),
            child: QrCodeAtom(
              matrix: matrix,
              size: qrSize,
              semanticLabel: 'QR code for Table $tableLabel',
              centerLogo: BrandLogoAtom(
                imageUrl: profile.logoUrl,
                size: qrSize * 0.24,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Scan to view menu & order',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.menuInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            url,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.menuMuted,
            ),
          ),
        ],
      ),
    );
  }
}
