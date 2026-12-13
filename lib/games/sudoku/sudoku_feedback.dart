import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// One place for Sudoku sound and haptic feedback.
/// Sound files are stored in assets/audio/.
class SudokuFeedback {
  bool soundOn = true;
  bool vibrationOn = true;

  final AudioPlayer _player = AudioPlayer();

  void tap() {
    _haptic(HapticFeedback.selectionClick);
  }

  void correct() {
    _haptic(HapticFeedback.lightImpact);
    _sound('correct.wav');
  }

  void mistake() {
    _haptic(HapticFeedback.vibrate);
    _sound('mistake.wav');
  }

  void unitComplete() {
    _haptic(HapticFeedback.mediumImpact);
    _sound('unit_complete.wav');
  }

  void hint() {
    _haptic(HapticFeedback.selectionClick);
    _sound('hint.wav');
  }

  void win() {
    _haptic(HapticFeedback.heavyImpact);
    _sound('win.wav');
  }

  void _haptic(Future<void> Function() effect) {
    if (vibrationOn) unawaited(effect());
  }

  void _sound(String fileName) {
    if (!soundOn) return;
    unawaited(_play(fileName));
  }

  Future<void> _play(String fileName) async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/$fileName'));
    } catch (_) {
      // Keep gameplay working if an audio asset is unavailable on a device.
    }
  }

  Future<void> dispose() => _player.dispose();
}
