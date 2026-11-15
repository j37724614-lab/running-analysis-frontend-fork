import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/recorded_local_analysis_request.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';

const anchors = AnchorResult(
  points: [
    AnchorPoint(0.1, 0.2),
    AnchorPoint(0.9, 0.2),
    AnchorPoint(0.9, 0.8),
    AnchorPoint(0.1, 0.8),
    AnchorPoint(0.5, 0.2),
    AnchorPoint(0.5, 0.8),
  ],
  leftToMidDistanceM: 10,
  midToRightDistanceM: 10,
  runwayWidthM: 1.22,
);

RecordState localRecordingState({int cameraCount = 1, AnchorResult? calibration = anchors}) =>
    RecordState(
      role: RecordRole.master,
      expectedCameraCount: cameraCount,
      myCameraIndex: 0,
      runnerId: 'runner-1',
      fps: 60,
      note: 'live jump',
      isLongJump: true,
      analysisMode: AnalysisMode.local,
      anchorResult: calibration,
    );

void main() {
  test('builds the existing Local request contract from a completed recording', () {
    final recordedAt = DateTime(2026, 10, 19, 11, 30);

    final request = buildRecordedLocalAnalysisRequest(
      state: localRecordingState(),
      videoPath: '/tmp/live-recording.mov',
      recordedAt: recordedAt,
    );

    expect(request.runnerId, 'runner-1');
    expect(request.date, recordedAt);
    expect(request.cameraCount, 1);
    expect(request.fps, 60);
    expect(request.note, 'live jump');
    expect(request.isLongJump, isTrue);
    expect(request.videos, hasLength(1));
    expect(request.videos.single.cameraIndex, 0);
    expect(request.videos.single.path, '/tmp/live-recording.mov');
    expect(request.videos.single.file, isNull);
    expect(request.videos.single.anchors, same(anchors));
    expect(recordingCaptureFps(localRecordingState()), request.videos.single.fps);
  });

  test('rejects multi-camera Local live recording before native analysis starts', () {
    expect(
      () => buildRecordedLocalAnalysisRequest(
        state: localRecordingState(cameraCount: 2),
        videoPath: '/tmp/live-recording.mov',
        recordedAt: DateTime(2026, 10, 19),
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('exactly one camera'),
        ),
      ),
    );
  });

  test('requires anchor calibration for formal Local metrics', () {
    expect(
      () => buildRecordedLocalAnalysisRequest(
        state: localRecordingState(calibration: null),
        videoPath: '/tmp/live-recording.mov',
        recordedAt: DateTime(2026, 10, 19),
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('anchor calibration'),
        ),
      ),
    );
  });

  test('does not let a slave device start an independent Local result', () {
    final state = localRecordingState().copyWith(role: RecordRole.slave);

    expect(
      () => buildRecordedLocalAnalysisRequest(
        state: state,
        videoPath: '/tmp/live-recording.mov',
        recordedAt: DateTime(2026, 10, 19),
      ),
      throwsA(
        isA<StateError>().having((error) => error.message, 'message', contains('master device')),
      ),
    );
  });
}
