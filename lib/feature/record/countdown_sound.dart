import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What to play as the countdown to the room's common start time goes on.
enum CountdownCue { none, tick, start }

/// Decides the cues of one countdown: a beep each time the whole seconds left change, from
/// [beepFromSeconds] down (the room starts about 2 s after the host presses start, so usually two
/// beeps), and the start tone once when the start time is reached. Every phone counts to the same
/// server time, so the room beeps together and the runner can go without watching a screen.
class CountdownCues {
  static const int beepFromSeconds = 3;

  /// A countdown first seen this long after the start time (the screen was opened again mid-take)
  /// does not play the start tone any more.
  static const Duration lateStartLimit = Duration(milliseconds: 500);

  int? _lastBeepSecond;
  bool _isOver = false;

  /// The cue for [remaining] time to the start (negative once it has passed).
  CountdownCue next(Duration remaining) {
    if (_isOver) return CountdownCue.none;
    if (remaining <= Duration.zero) {
      _isOver = true;
      return remaining > -lateStartLimit ? CountdownCue.start : CountdownCue.none;
    }
    final seconds = (remaining.inMilliseconds / Duration.millisecondsPerSecond).ceil();
    if (seconds > beepFromSeconds || seconds == _lastBeepSecond) return CountdownCue.none;
    _lastBeepSecond = seconds;
    return CountdownCue.tick;
  }
}

/// Plays the cues: a short 880 Hz beep with a light vibration for each second, a long 1700 Hz tone
/// with a strong vibration at the start. The sound plays with the phone in silent mode and mixes
/// with other audio. The camera records without sound, so the beeps are not in the video.
class CountdownSound {
  static const String _beepAsset = 'sounds/countdown_beep.wav';
  static const String _startAsset = 'sounds/record_start.wav';

  static AudioPlayer? _beepPlayer;
  static AudioPlayer? _startPlayer;

  static final AudioContext _audioContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  static Future<void> play(CountdownCue cue) async {
    try {
      switch (cue) {
        case CountdownCue.none:
          return;
        case CountdownCue.tick:
          await HapticFeedback.mediumImpact();
          await _playAsset(_beepPlayer ??= AudioPlayer(), _beepAsset);
        case CountdownCue.start:
          await HapticFeedback.heavyImpact();
          await _playAsset(_startPlayer ??= AudioPlayer(), _startAsset);
      }
    } catch (e) {
      // a cue that cannot play must not disturb the take
      if (kDebugMode) print('倒數提示音播放失敗: $e');
    }
  }

  static Future<void> _playAsset(AudioPlayer player, String asset) async {
    await player.stop();
    await player.play(AssetSource(asset), ctx: _audioContext);
  }
}
