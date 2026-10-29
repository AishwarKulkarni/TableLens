import 'package:flutter/material.dart';
import '../../../../core/domain/models/venue.dart';
import '../../../../core/domain/models/restaurant_table.dart';
import '../../../../core/domain/models/venue_theme.dart';

/// Top header bar for Customer AR Viewer displaying venue identity and table badge.
class ArViewerHeader extends StatelessWidget {
  final Venue venue;
  final RestaurantTable table;
  final VenueTheme theme;
  final bool isStudioMode;
  final VoidCallback onToggleMode;

  const ArViewerHeader({
    super.key,
    required this.venue,
    required this.table,
    required this.theme,
    required this.isStudioMode,
    required this.onToggleMode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Venue Brand: Logo image (max 40h x 140w) or uppercase text fallback
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 40, maxWidth: 140),
            child: theme.logoUrl != null && theme.logoUrl!.isNotEmpty
                ? Image.network(
                    theme.logoUrl!,
                    fit: BoxFit.contain,
                    alignment: Alignment.centerLeft,
                    errorBuilder: (context, error, stackTrace) => _buildTextLogo(),
                  )
                : _buildTextLogo(),
          ),

          // Badges group: Table number and AR/Studio mode switch
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Table Number badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: Text(
                  'TABLE ${table.tableNumber}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Mode toggle button
              InkWell(
                onTap: onToggleMode,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isStudioMode
                        ? theme.primaryColor.withOpacity(0.2)
                        : Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isStudioMode
                          ? theme.primaryColor.withOpacity(0.6)
                          : Colors.white.withOpacity(0.15),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isStudioMode ? Icons.auto_awesome : Icons.camera_alt_outlined,
                        size: 13,
                        color: isStudioMode ? theme.primaryColor : Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isStudioMode ? '3D Studio' : 'AR Mode',
                        style: TextStyle(
                          color: isStudioMode ? Colors.white : Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTextLogo() {
    return Text(
      venue.name.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: Colors.white,
      ),
    );
  }
}

