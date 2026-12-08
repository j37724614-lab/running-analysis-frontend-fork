import 'dart:math' as math;

import 'camera_level_model.dart';

/// Notices a camera that was knocked or moved (tripod bumped, phone slid), from its level, once
/// per move:
/// - during a take, against the angle the take started at, as soon as it is off by
///   [alertDegrees]; once it is back near that angle a new move alerts again;
/// - between takes, against the angle it stood still at: when it stands still at an angle
///   [alertDegrees] off, which then becomes where it stands.
class LevelShiftMonitor {
  static const double alertDegrees = 5.0;
  // Back within this much under the threshold before alerting again, so that hovering around the
  // threshold does not alert over and over.
  static const double rearmMarginDegrees = 1.0;
  static const double stableToleranceDegrees = 1.0;
  static const Duration stableDuration = Duration(seconds: 3);

  CameraLevelData? _baseline;
  CameraLevelData? _settlingAngles;
  DateTime? _settlingSince;
  bool _isRecording = false;
  bool _hasAlerted = false;

  /// A take started: the angle now is the one to keep.
  void startRecording(CameraLevelData? angles) {
    _isRecording = true;
    _baseline = angles;
    _hasAlerted = false;
  }

  /// The take ended: where the camera stands is learned again once it stands still.
  void stopRecording() {
    _isRecording = false;
    _baseline = null;
    _hasAlerted = false;
    _settlingAngles = null;
  }

  /// The latest level; returns how many degrees the camera moved when that should be reported.
  double? update(CameraLevelData angles, DateTime now) {
    final isStable = _trackStability(angles, now);
    final baseline = _baseline;
    if (baseline == null) {
      if (!_isRecording && isStable) _baseline = angles;
      return null;
    }
    final drift = driftBetween(baseline, angles);
    if (drift < alertDegrees - rearmMarginDegrees) {
      _hasAlerted = false;
      return null;
    }
    if (drift < alertDegrees || _hasAlerted) return null;
    if (_isRecording) {
      _hasAlerted = true;
      return drift;
    }
    if (!isStable) return null;
    _baseline = angles;
    return drift;
  }

  static double driftBetween(CameraLevelData from, CameraLevelData to) =>
      math.max((to.roll - from.roll).abs(), (to.pitch - from.pitch).abs());

  bool _trackStability(CameraLevelData angles, DateTime now) {
    final settling = _settlingAngles;
    if (settling == null || driftBetween(settling, angles) > stableToleranceDegrees) {
      _settlingAngles = angles;
      _settlingSince = now;
      return false;
    }
    return now.difference(_settlingSince!) >= stableDuration;
  }
}
