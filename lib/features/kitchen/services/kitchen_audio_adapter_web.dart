import 'dart:async';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;
import 'kitchen_audio_adapter.dart';

/// Web implementation of [KitchenAudioAdapter] synthesizing two-tone chimes (880 Hz -> 1175 Hz)
/// via the Web Audio API without requiring any external audio asset downloads.
class WebKitchenAudioAdapter implements KitchenAudioAdapter {
  web.AudioContext? _audioContext;
  bool _isMuted = false;
  bool _isUnlocked = false;

  @override
  bool get isMuted => _isMuted;

  @override
  bool get isUnlocked => _isUnlocked;

  @override
  Future<void> init() async {
    final cached = web.window.localStorage.getItem(KitchenAudioAdapter.storageKey);
    if (cached != null) {
      _isMuted = cached == 'true';
    }
  }

  @override
  Future<void> unlockAudio() async {
    try {
      _audioContext ??= web.AudioContext();
      if (_audioContext!.state == 'suspended') {
        await _audioContext!.resume().toDart;
      }
      _isUnlocked = true;
    } catch (e) {
      debugPrint('Failed to unlock Web Audio API: $e');
    }
  }

  @override
  Future<void> toggleMute() async {
    await setMuted(!_isMuted);
  }

  @override
  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    try {
      web.window.localStorage.setItem(KitchenAudioAdapter.storageKey, muted.toString());
    } catch (e) {
      debugPrint('Failed to persist kitchen mute state: $e');
    }
  }

  @override
  void playOrderAlert() {
    if (_isMuted) return;
    try {
      _audioContext ??= web.AudioContext();
      if (_audioContext!.state == 'suspended') {
        _audioContext!.resume();
      }
      _isUnlocked = true;

      final now = _audioContext!.currentTime;

      // Note 1: 880.0 Hz (A5) for 150ms
      _playTone(880.0, now, 0.15);

      // Note 2: 1174.66 Hz (~1175 Hz D6) for 250ms with 120ms overlap
      _playTone(1174.66, now + 0.12, 0.25);
    } catch (e) {
      debugPrint('Error playing synthesized kitchen order alert: $e');
    }
  }

  void _playTone(double freq, double startTime, double duration) {
    if (_audioContext == null) return;
    try {
      final osc = _audioContext!.createOscillator();
      final gain = _audioContext!.createGain();

      osc.type = 'sine';
      osc.frequency.value = freq;

      // Smooth attack and exponential decay envelope
      gain.gain.setValueAtTime(0.0, startTime);
      gain.gain.linearRampToValueAtTime(0.4, startTime + 0.02);
      gain.gain.exponentialRampToValueAtTime(0.001, startTime + duration);

      osc.connect(gain);
      gain.connect(_audioContext!.destination);

      osc.start(startTime);
      osc.stop(startTime + duration);
    } catch (e) {
      debugPrint('Error synthesizing tone $freq Hz: $e');
    }
  }

  @override
  void dispose() {
    try {
      _audioContext?.close();
    } catch (_) {}
    _audioContext = null;
  }
}

KitchenAudioAdapter createDefaultKitchenAudioAdapter() => WebKitchenAudioAdapter();
