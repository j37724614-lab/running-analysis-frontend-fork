/// 「跑步方向」: how the athlete runs across the image, sent to the backend as `runningDirection`.
///
/// [auto] lets the analysis find it out from the tracked people. With a set direction the analysis
/// faces every runway camera that way before tracking and ignores people moving the other way; on a
/// camera where the athlete clearly ran the other way (wrong setting, or a phone on the far side of
/// the runway) it still follows the real direction and says so on the result.
class RunningDirection {
  RunningDirection._();

  static const auto = 'auto';
  static const leftToRight = 'left_to_right';
  static const rightToLeft = 'right_to_left';
  static const values = [auto, leftToRight, rightToLeft];

  /// A stored or received value, or [auto] when it is missing or unknown (older saved takes).
  static String normalize(Object? value) => values.contains(value) ? value as String : auto;
}
