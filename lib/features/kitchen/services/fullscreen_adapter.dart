import 'dart:async';
import 'fullscreen_adapter_stub.dart'
    if (dart.library.html) 'fullscreen_adapter_web.dart';

/// Contract for toggling browser fullscreen mode on kitchen monitors and tablets.
abstract class FullscreenAdapter {
  bool get isFullscreen;

  Future<void> toggleFullscreen();
  Future<void> enterFullscreen();
  Future<void> exitFullscreen();

  factory FullscreenAdapter.defaultAdapter() => createDefaultFullscreenAdapter();
}

/// In-memory/Noop implementation of [FullscreenAdapter] for tests and headless VM.
class MemoryFullscreenAdapter implements FullscreenAdapter {
  bool _isFullscreen = false;
  int toggleCallCount = 0;

  @override
  bool get isFullscreen => _isFullscreen;

  @override
  Future<void> toggleFullscreen() async {
    _isFullscreen = !_isFullscreen;
    toggleCallCount++;
  }

  @override
  Future<void> enterFullscreen() async {
    _isFullscreen = true;
  }

  @override
  Future<void> exitFullscreen() async {
    _isFullscreen = false;
  }
}
