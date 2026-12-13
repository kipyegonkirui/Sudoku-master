import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Looping background music. Pauses when the app goes to the background and
/// resumes when it returns. The on/off choice is saved under 'set_music'.
class MusicService with WidgetsBindingObserver {
  MusicService._();
  static final MusicService instance = MusicService._();

  static const _prefKey = 'set_music';
  static const _volume = 0.28;

  /// Settings screen listens to this to show the current switch state.
  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  AudioPlayer? _player;
  bool _inited = false;
  bool _playing = false;

  Future<void> init() async {
    if (_inited) return;
    _inited = true;
    try {
      final p = await SharedPreferences.getInstance();
      enabled.value = p.getBool(_prefKey) ?? true;
    } catch (_) {}
    WidgetsBinding.instance.addObserver(this);
    if (enabled.value) unawaited(_start());
  }

  Future<void> setEnabled(bool on) async {
    enabled.value = on;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_prefKey, on);
    } catch (_) {}
    if (on) {
      await _start();
    } else {
      await _stop();
    }
  }

  Future<void> _start() async {
    if (_playing) return;
    try {
      _player ??= AudioPlayer();
      final player = _player!;
      // Mix with sound effects and other apps instead of taking audio focus.
      await player.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_volume);
      await player.play(AssetSource('audio/bg_music.ogg'));
      _playing = true;
    } catch (_) {
      // Music is optional; never block the game if audio is unavailable.
      _playing = false;
    }
  }

  Future<void> _stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
    _playing = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final player = _player;
    if (player == null) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (enabled.value && _playing) unawaited(player.resume().catchError((_) {}));
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        if (_playing) unawaited(player.pause().catchError((_) {}));
    }
  }
}
