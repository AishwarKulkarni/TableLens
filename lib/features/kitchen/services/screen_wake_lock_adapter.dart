import 'dart:async';
import 'screen_wake_lock_adapter_stub.dart'
    if (dart.library.html) 'screen_wake_lock_adapter_web.dart';

/// Contract for acquiring and releasing screen wake lock on kitchen tablets.
abstract class ScreenWakeLockAdapter {
  bool get isLocked;

  Future<bool> requestWakeLock();
  Future<void> releaseWakeLock();

  factory ScreenWakeLockAdapter.defaultAdapter() => createDefaultScreenWakeLockAdapter();
}

/// In-memory/Noop implementation of [ScreenWakeLockAdapter] for tests and headless VM.
class MemoryScreenWakeLockAdapter implements ScreenWakeLockAdapter {
  bool _isLocked = false;
  int requestCallCount = 0;
  int releaseCallCount = 0;

  @override
  bool get isLocked => _isLocked;

  @override
  Future<bool> requestWakeLock() async {
    _isLocked = true;
    requestCallCount++;
    return true;
  }

  @override
  Future<void> releaseWakeLock() async {
    _isLocked = false;
    releaseCallCount++;
  }
}
