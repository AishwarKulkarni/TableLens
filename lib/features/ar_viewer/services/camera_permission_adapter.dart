import 'package:flutter/foundation.dart';

/// Adapter interface for requesting and checking camera permissions across platforms.
abstract class CameraPermissionAdapter {
  Future<bool> requestCameraPermission();
}

/// Default platform implementation of [CameraPermissionAdapter].
class DefaultCameraPermissionAdapter implements CameraPermissionAdapter {
  const DefaultCameraPermissionAdapter();

  @override
  Future<bool> requestCameraPermission() async {
    // In web browser environments without native plugins, permission is requested
    // via navigator.mediaDevices.getUserMedia when the camera stream starts.
    // Default to true; if stream fails, fallback triggers gracefully.
    return true;
  }
}

