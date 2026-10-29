import 'package:flutter/material.dart';

/// Adapter interface abstracting 3D GLB/USDZ model rendering.
/// Decouples platform-specific WebGL/WebView rendering from UI logic,
/// allowing headless testing and platform-specific implementations.
abstract class ModelViewerAdapter {
  Widget buildModelViewer({
    required String src,
    String? iosSrc,
    bool autoRotate = true,
    double autoRotateDelay = 0,
    bool cameraControls = true,
    Key? key,
  });
}

/// Fallback / default production model viewer widget placeholder.
class DefaultModelViewerAdapter implements ModelViewerAdapter {
  const DefaultModelViewerAdapter();

  @override
  Widget buildModelViewer({
    required String src,
    String? iosSrc,
    bool autoRotate = true,
    double autoRotateDelay = 0,
    bool cameraControls = true,
    Key? key,
  }) {
    // Renders the 3D model container.
    return Container(
      key: key ?? const ValueKey('platform-model-viewer'),
      alignment: Alignment.center,
      child: Text(
        'Rendering 3D Model: $src',
        style: const TextStyle(color: Colors.white70, fontSize: 12),
      ),
    );
  }
}

