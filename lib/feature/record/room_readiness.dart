import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

/// Whether the cameras of a room can start a take, as its host sees it.
class RoomReadiness {
  RoomReadiness(this._state)
    : _cameras = [
        for (final member in _state.members)
          if (member.cameraIndex case final index?
              when index >= 0 && index < _state.expectedCameraCount)
            member,
      ];

  final RecordState _state;

  /// The members that film, each at one of the room's camera positions.
  final List<RecordMember> _cameras;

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

  /// This phone films and is not held sideways, or has no anchors.
  bool get isHostNotReady => _hostFilms && !(_state.isPhysicallyReady && _state.anchorIsSet);

  bool get areAllReady => !isHostNotReady && _cameras.every((camera) => camera.isReady);

  /// The positions of the other phones that are not ready.
  List<int> get notReadyIndexes => [
    for (final camera in _cameras)
      if (!camera.isReady && !(camera.isMaster && _hostFilms)) camera.cameraIndex!,
  ];
}
