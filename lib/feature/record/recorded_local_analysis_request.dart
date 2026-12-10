import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

int recordingCaptureFps(RecordState state) => state.fps;

/// Converts a completed single-device recording into the same request consumed
/// by Upload All's Local analysis path.
///
/// The recording workflow deliberately keeps this validation in one place so
/// the camera UI never needs to know the native bridge's input contract.
AnalysisRequest buildRecordedLocalAnalysisRequest({
  required RecordState state,
  required String videoPath,
  required DateTime recordedAt,
}) {
  if (state.analysisMode != AnalysisMode.local) {
    throw StateError('Recorded Local analysis requires Local mode.');
  }
  if (state.expectedCameraCount != 1) {
    throw StateError('Local recording currently supports exactly one camera.');
  }
  if (state.role != RecordRole.master) {
    throw StateError('Local recording analysis must run on the master device.');
  }
  if (state.myCameraIndex != 0) {
    throw StateError('The Local recording device must be Camera 1.');
  }
  final runnerId = state.runnerId;
  if (runnerId == null || runnerId.isEmpty) {
    throw StateError('Local recording requires a selected runner.');
  }
  final anchors = state.anchorResult;
  if (anchors == null) {
    throw StateError('Local recording requires anchor calibration.');
  }
  if (videoPath.isEmpty) {
    throw ArgumentError.value(videoPath, 'videoPath', 'Recorded video path cannot be empty.');
  }

  return AnalysisRequest(
    runnerId: runnerId,
    date: recordedAt,
    cameraCount: 1,
    fps: recordingCaptureFps(state),
    note: state.note,
    isLongJump: state.isLongJump,
    runningDirection: state.runningDirection,
    videos: [
      AnalysisVideoInput(
        cameraIndex: 0,
        fps: recordingCaptureFps(state).toDouble(),
        rotationDegrees: 0,
        // RunnerAnalysisKit reads the oriented dimensions directly from the
        // recorded file and scales the normalized anchors there.
        frameWidth: 0,
        frameHeight: 0,
        path: videoPath,
        anchors: anchors,
      ),
    ],
  );
}
