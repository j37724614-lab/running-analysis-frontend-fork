import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

/// Whether the cameras of a room can start a take, as its host sees it.
class RoomReadiness {
  RoomReadiness(this._state);

  final RecordState _state;

  /// The members that film, each at one of the room's camera positions.
  late final List<RecordMember> _cameras = _state.members.where(films).toList();

  /// [member] films at one of the room's camera positions.
  bool films(RecordMember member) => switch (member.cameraIndex) {
    final index? => index >= 0 && index < _state.expectedCameraCount,
    null => false,
  };

  late final int connectedCount = {for (final camera in _cameras) camera.cameraIndex}.length;

  bool get areAllConnected =>
      _state.expectedCameraCount > 0 && connectedCount == _state.expectedCameraCount;

  /// The camera positions taken by more than one phone, in order.
  late final List<int> duplicatedIndexes = [
    for (var index = 0; index < _state.expectedCameraCount; index++)
      if (_cameras.where((camera) => camera.cameraIndex == index).length > 1) index,
  ];

  bool isDuplicated(int? cameraIndex) => duplicatedIndexes.contains(cameraIndex);

  bool get _hostFilms => _state.isRecordingEnabled && _state.myCameraIndex != null;

  /// This phone films and is not held sideways, or has no anchors (which 純錄影 does not need).
  bool get isHostNotReady => _hostFilms && !_state.cameraIsReady;

  bool get areAllReady => !isHostNotReady && _cameras.every((camera) => camera.isReady);

  /// The cameras moved since their anchors were set, by position (none in a 純錄影 room, which
  /// needs no anchors).
  late final Map<int, double> anchorMovedCameras = {
    if (!_state.recordOnly)
      for (final camera in _cameras)
        if (camera.anchorShiftDegrees != null) camera.cameraIndex!: camera.anchorShiftDegrees!,
  };

  /// The long jump's pit camera, by position, when it says its take-off line is not locked: the
  /// board is then looked for by colour alone, which fails in dusk shade.
  late final int? pitCameraWithoutTakeoffLine = [
    if (!_state.recordOnly)
      for (final camera in _cameras)
        if (camera.takeoffLineLocked == false &&
            isLongJumpPitCamera(
              isLongJump: _state.isLongJump,
              cameraIndex: camera.cameraIndex,
              cameraCount: _state.expectedCameraCount,
            ))
          camera.cameraIndex!,
  ].firstOrNull;

  /// The positions of the other phones that are not ready.
  List<int> get notReadyIndexes => [
    for (final camera in _cameras)
      if (!camera.isReady && !(camera.isMaster && _hostFilms)) camera.cameraIndex!,
  ];
}
