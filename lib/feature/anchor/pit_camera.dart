import 'dart:math' as math;

/// Whether camera [cameraIndex] (0-based) of a take filmed with [cameraCount] cameras is the long
/// jump's pit camera: the last one (one camera: that one). Only that camera gets the sand-pit
/// corner suggestion, the take-off board check and the 「起跳線到沙坑距離」 field; the cameras before
/// it frame the runway. The pipeline takes the last camera as the pit camera too.
bool isLongJumpPitCamera({
  required bool isLongJump,
  required int? cameraIndex,
  required int? cameraCount,
}) =>
    isLongJump &&
    cameraIndex != null &&
    cameraCount != null &&
    cameraIndex == math.max(1, cameraCount) - 1;

/// What a long-jump camera films, told by its position: the last camera films the sand pit and the
/// take-off board, the ones before it the runway.
enum LongJumpCameraRole { runway, pit }

/// The role of camera [cameraIndex] (0-based) of [cameraCount]; null when this is not a long jump,
/// when the position is not picked yet, or when it is not one of the room's cameras.
LongJumpCameraRole? longJumpCameraRole({
  required bool isLongJump,
  required int? cameraIndex,
  required int cameraCount,
}) {
  if (!isLongJump || cameraIndex == null || cameraIndex < 0 || cameraIndex >= cameraCount) {
    return null;
  }
  return cameraIndex == cameraCount - 1 ? LongJumpCameraRole.pit : LongJumpCameraRole.runway;
}
