import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'app_progress.dart';

/// Looping background music. Plays while the app is open, pauses in the
/// background, and follows the Music setting.
class BackgroundMusic with WidgetsBindingObserver {
  BackgroundMusic._();
  static final instance = BackgroundMusic._();

  static const _track = 'audio/gentle_focus.mp3';
  final _player = AudioPlayer();
  bool _listening = false;

  /// Whether music is on. The speaker button on the game screen listens to this.
  final enabledNotifier = ValueNotifier<bool>(true);

  Future<void> start() async {
    enabledNotifier.value = (await AppSettings.load()).music;
    if (!_listening) {
      _listening = true;
      WidgetsBinding.instance.addObserver(this);
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(0.35);
    }
    if (enabledNotifier.value) {
      await _player.play(AssetSource(_track));
    } else {
      await _player.stop();
    }
  }

  /// Called from the Music switch in Settings.
  Future<void> setEnabled(bool on) async {
    enabledNotifier.value = on;
    if (on) {
      await _player.play(AssetSource(_track));
    } else {
      await _player.stop();
    }
  }

  /// Flips music on or off and saves the choice.
  Future<void> toggle() async {
    final settings = await AppSettings.load();
    settings.music = !enabledNotifier.value;
    await settings.save();
    await setEnabled(settings.music);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _player.pause();
    } else if (state == AppLifecycleState.resumed && enabledNotifier.value) {
      _player.resume();
    }
  }
}
