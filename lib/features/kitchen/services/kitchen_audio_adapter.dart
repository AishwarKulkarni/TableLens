import 'dart:async';
import 'kitchen_audio_adapter_stub.dart'
    if (dart.library.html) 'kitchen_audio_adapter_web.dart';

/// Contract for synthesized kitchen order audio alerts and mute persistence.
abstract class KitchenAudioAdapter {
  static const String storageKey = 'tablelens_kitchen_muted';

  bool get isMuted;
  bool get isUnlocked;

  Future<void> init();
  Future<void> unlockAudio();
  Future<void> toggleMute();
  Future<void> setMuted(bool muted);
  void playOrderAlert();
  void dispose();

  factory KitchenAudioAdapter.defaultAdapter() => createDefaultKitchenAudioAdapter();
}

/// In-memory implementation of [KitchenAudioAdapter] for testing and headless VM.
class MemoryKitchenAudioAdapter implements KitchenAudioAdapter {
  bool _isMuted;
  bool _isUnlocked;
  int playAlertCallCount = 0;
  int unlockCallCount = 0;

  MemoryKitchenAudioAdapter({bool initialMuted = false, bool initialUnlocked = false})
      : _isMuted = initialMuted,
        _isUnlocked = initialUnlocked;

  @override
  bool get isMuted => _isMuted;

  @override
  bool get isUnlocked => _isUnlocked;

  @override
  Future<void> init() async {}

  @override
  Future<void> unlockAudio() async {
    _isUnlocked = true;
    unlockCallCount++;
  }

  @override
  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
  }

  @override
  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
  }

  @override
  void playOrderAlert() {
    if (_isMuted || !_isUnlocked) return;
    playAlertCallCount++;
  }

  @override
  void dispose() {}
}
