import 'camera_level_model.dart';
import 'level_shift_monitor.dart';

/// Notices a camera that was moved after its anchors were set (someone bumped the tripod while
/// waiting for the next take): its anchors may no longer fit the picture.
///
/// Compares the level with the one the anchors were set at. A move counts once the camera stands
/// still [LevelShiftMonitor.alertDegrees] or more off (so turning it by hand is not reported half
/// way); once it stands back within [backDegrees] the move is over.
class AnchorShiftWatch {
  static const double backDegrees =
      LevelShiftMonitor.alertDegrees - LevelShiftMonitor.rearmMarginDegrees;

  CameraLevelData? _atAnchor;
  CameraLevelData? _settlingAngles;
  DateTime? _settlingSince;
  double? _moved;

  /// The anchors were set (or confirmed) with the camera at [level]; null: no anchors, or no level.
  void anchorsSetAt(CameraLevelData? level) {
    _atAnchor = level != null && level.isAvailable ? level : null;
    _moved = null;
    _settlingAngles = null;
  }

  /// How far the camera moved from its anchors' level, or null when it did not (or has no
  /// anchors). Changes only on [update].
  double? get moved => _moved;

  /// The latest level; returns whether [moved] changed.
  bool update(CameraLevelData level, DateTime now) {
    final atAnchor = _atAnchor;
    if (atAnchor == null || !level.isAvailable) return false;
    final drift = LevelShiftMonitor.driftBetween(atAnchor, level);
    final before = _moved;
    if (drift < backDegrees) {
      _moved = null;
    } else if (drift >= LevelShiftMonitor.alertDegrees && _standsStill(level, now)) {
      _moved = drift;
    }
    return before != _moved;
  }

  bool _standsStill(CameraLevelData level, DateTime now) {
    final settling = _settlingAngles;
    if (settling == null ||
        LevelShiftMonitor.driftBetween(settling, level) >
            LevelShiftMonitor.stableToleranceDegrees) {
      _settlingAngles = level;
      _settlingSince = now;
      return false;
    }
    return now.difference(_settlingSince!) >= LevelShiftMonitor.stableDuration;
  }
}
