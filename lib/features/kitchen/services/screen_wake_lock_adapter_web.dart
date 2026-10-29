import 'dart:async';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;
import 'screen_wake_lock_adapter.dart';

/// Web implementation of [ScreenWakeLockAdapter] using the W3C Screen Wake Lock API
/// (`navigator.wakeLock.request('screen')`).
class WebScreenWakeLockAdapter implements ScreenWakeLockAdapter {
  web.WakeLockSentinel? _sentinel;

  @override
  bool get isLocked => _sentinel != null && !(_sentinel!.released);

  @override
  Future<bool> requestWakeLock() async {
    try {
      final wakeLock = web.window.navigator.wakeLock;
      final sentinel = await wakeLock.request('screen').toDart;
      _sentinel = sentinel;
      _sentinel?.onrelease = ((web.Event _) {
        _sentinel = null;
      }).toJS;
      return true;
    } catch (e) {
      debugPrint('Screen Wake Lock request failed or not supported: $e');
      return false;
    }
  }

  @override
  Future<void> releaseWakeLock() async {
    try {
      if (_sentinel != null && !_sentinel!.released) {
        await _sentinel!.release().toDart;
      }
    } catch (e) {
      debugPrint('Error releasing screen wake lock: $e');
    } finally {
      _sentinel = null;
    }
  }
}

ScreenWakeLockAdapter createDefaultScreenWakeLockAdapter() => WebScreenWakeLockAdapter();
