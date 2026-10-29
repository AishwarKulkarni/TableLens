import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/kitchen_dashboard_controller.dart';
import 'kitchen_theme.dart';

/// Top application bar for the Kitchen Dashboard.
class KitchenHeaderBar extends StatelessWidget {
  final String venueName;
  final String formattedTime;
  final KitchenConnectionStatus connectionStatus;
  final bool isMuted;
  final int completedCount;
  final VoidCallback onToggleSound;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onRefresh;
  final VoidCallback? onOpenHistory;

  const KitchenHeaderBar({
    super.key,
    required this.venueName,
    required this.formattedTime,
    required this.connectionStatus,
    required this.isMuted,
    required this.completedCount,
    required this.onToggleSound,
    required this.onToggleFullscreen,
    required this.onRefresh,
    this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: KitchenTheme.headerSurface,
        border: Border(
          bottom: BorderSide(color: KitchenTheme.cardBorder, width: 2),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 1500;

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _buildBrandBadge(),
                    const SizedBox(width: 10),
                    _buildConnectionBadge(),
                    const SizedBox(width: 10),
                    _buildClock(),
                    const SizedBox(width: 12),
                    Expanded(child: _buildVenueNamePill()),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSoundButton(),
                      const SizedBox(width: 8),
                      _buildFullscreenButton(),
                      const SizedBox(width: 8),
                      _buildHistoryButton(),
                      const SizedBox(width: 8),
                      _buildRefreshButton(),
                      const SizedBox(width: 8),
                      _buildAdminButton(context),
                    ],
                  ),
                ),
              ],
            );
          }

          return Row(
            children: [
              _buildBrandBadge(),
              const SizedBox(width: 12),
              _buildConnectionBadge(),
              const SizedBox(width: 12),
              _buildClock(),
              const SizedBox(width: 12),
              const Text(
                '|',
                style: TextStyle(color: KitchenTheme.cardBorder, fontSize: 18),
              ),
              const SizedBox(width: 12),
              _buildVenueNamePill(),
              const Spacer(),
              _buildSoundButton(),
              const SizedBox(width: 8),
              _buildFullscreenButton(),
              const SizedBox(width: 8),
              _buildHistoryButton(),
              const SizedBox(width: 8),
              _buildRefreshButton(),
              const SizedBox(width: 8),
              _buildAdminButton(context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBrandBadge() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFF5722).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFF5722), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'TABLELENS KITCHEN',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Kitchen Dashboard (FIFO Queue)',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConnectionBadge() {
    final isLive = connectionStatus == KitchenConnectionStatus.live;
    final color = isLive ? KitchenTheme.normalGreen : KitchenTheme.warningAmber;
    final label = isLive ? 'LIVE' : 'RECONNECTING (POLLING MODE)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(isLive ? '●' : '⚠️', style: TextStyle(color: color, fontSize: 11)),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClock() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: KitchenTheme.pillBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        formattedTime,
        style: const TextStyle(
          color: KitchenTheme.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _buildVenueNamePill() {
    return Text(
      venueName,
      style: const TextStyle(
        color: KitchenTheme.textSecondary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildSoundButton() {
    return ElevatedButton.icon(
      onPressed: onToggleSound,
      icon: Text(isMuted ? '🔇' : '🔊', style: const TextStyle(fontSize: 14)),
      label: Text(isMuted ? 'Muted' : 'Sound On'),
      style: ElevatedButton.styleFrom(
        backgroundColor: isMuted ? KitchenTheme.cardBorder : KitchenTheme.pillBackground,
        foregroundColor: KitchenTheme.textPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildFullscreenButton() {
    return OutlinedButton.icon(
      onPressed: onToggleFullscreen,
      icon: const Text('⛶', style: TextStyle(fontSize: 15, color: KitchenTheme.textSecondary)),
      label: const Text('Fullscreen'),
      style: OutlinedButton.styleFrom(
        foregroundColor: KitchenTheme.textSecondary,
        side: const BorderSide(color: KitchenTheme.cardBorder),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildHistoryButton() {
    return OutlinedButton.icon(
      onPressed: onOpenHistory,
      icon: const Text('📜', style: TextStyle(fontSize: 14)),
      label: Text('History ($completedCount)'),
      style: OutlinedButton.styleFrom(
        foregroundColor: KitchenTheme.textSecondary,
        side: const BorderSide(color: KitchenTheme.cardBorder),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildRefreshButton() {
    return IconButton(
      tooltip: 'Refresh orders',
      onPressed: onRefresh,
      icon: const Icon(Icons.refresh, color: KitchenTheme.textSecondary, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: KitchenTheme.pillBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildAdminButton(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => context.go('/admin'),
      icon: const Icon(Icons.settings_outlined, size: 16),
      label: const Text('Admin ↗'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF334155),
        foregroundColor: KitchenTheme.textPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
