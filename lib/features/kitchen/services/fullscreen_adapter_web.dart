import 'dart:async';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;
import 'fullscreen_adapter.dart';

/// Web implementation of [FullscreenAdapter] using the Fullscreen API.
class WebFullscreenAdapter implements FullscreenAdapter {
  @override
  bool get isFullscreen => web.document.fullscreenElement != null;

  @override
  Future<void> toggleFullscreen() async {
    if (isFullscreen) {
      await exitFullscreen();
    } else {
      await enterFullscreen();
    }
  }

  @override
  Future<void> enterFullscreen() async {
    try {
      await web.document.documentElement?.requestFullscreen().toDart;
    } catch (e) {
      debugPrint('Failed to enter fullscreen: $e');
    }
  }

  @override
  Future<void> exitFullscreen() async {
    try {
      await web.document.exitFullscreen().toDart;
    } catch (e) {
      debugPrint('Failed to exit fullscreen: $e');
    }
  }
}

FullscreenAdapter createDefaultFullscreenAdapter() => WebFullscreenAdapter();
