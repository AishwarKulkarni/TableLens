import 'package:flutter/material.dart';
import '../../../../core/domain/models/dish.dart';
import '../../../../core/gateway/tablelens_gateway.dart';
import '../../services/model_viewer_adapter.dart';

/// Interactive 3D Model Stage positioned lower-center (48% y-offset),
/// with smooth fallback to high-resolution photo when 3D model is absent.
class Dish3dStage extends StatelessWidget {
  final Dish dish;
  final StorageService storageService;
  final ModelViewerAdapter modelViewerAdapter;

  const Dish3dStage({
    super.key,
    required this.dish,
    required this.storageService,
    required this.modelViewerAdapter,
  });

  @override
  Widget build(BuildContext context) {
    final hasGlb = dish.modelGlbPath != null && dish.modelGlbPath!.trim().isNotEmpty;

    return Align(
      // Positioned lower-center: top 48% offset leaves top 35% for camera/header
      // and bottom 30% for the floating dish card
      alignment: const Alignment(0.0, -0.04), // Centered near 48% vertical mark
      child: SizedBox(
        width: 320,
        height: 320,
        child: hasGlb ? _build3dModelStage() : _buildPhotoFallback(),
      ),
    );
  }

  Widget _build3dModelStage() {
    final glbUrl = storageService.getAssetPublicUrl(
      bucket: 'dish-models',
      path: dish.modelGlbPath!,
    );

    final usdzUrl = dish.modelUsdzPath != null && dish.modelUsdzPath!.trim().isNotEmpty
        ? storageService.getAssetPublicUrl(
            bucket: 'dish-models',
            path: dish.modelUsdzPath!,
          )
        : null;

    return modelViewerAdapter.buildModelViewer(
      key: ValueKey('3d-model-${dish.id}'),
      src: glbUrl,
      iosSrc: usdzUrl,
      autoRotate: true,
      autoRotateDelay: 0,
      cameraControls: true,
    );
  }

  Widget _buildPhotoFallback() {
    final photoUrl = dish.photoPath != null && dish.photoPath!.trim().isNotEmpty
        ? storageService.getAssetPublicUrl(
            bucket: 'dish-photos',
            path: dish.photoPath!,
          )
        : null;

    return Center(
      key: const ValueKey('dish-photo-fallback'),
      child: Container(
        width: 260,
        height: 260,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photoUrl != null)
              Image.network(
                photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildPlaceholderPhoto(),
              )
            else
              _buildPlaceholderPhoto(),

            // Badge indicating photo view
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.photo_camera_outlined, size: 14, color: Colors.white70),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Photo View (3D unavailable)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderPhoto() {
    return Container(
      color: const Color(0xFF1E293B),
      child: const Center(
        child: Icon(
          Icons.restaurant_menu,
          size: 64,
          color: Colors.white24,
        ),
      ),
    );
  }
}
