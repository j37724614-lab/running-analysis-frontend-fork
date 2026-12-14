// Each long-jump site enters its own take-off line to sand-pit distance with the pit size; it must
// reach the server with the pit camera's anchors and survive every place the anchors are kept.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/entities/takeoff_board_line.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/analysis/local_sync_job_store.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _points = [
  AnchorPoint(0.1, 0.2),
  AnchorPoint(0.9, 0.2),
  AnchorPoint(0.9, 0.8),
  AnchorPoint(0.1, 0.8),
  AnchorPoint(0.5, 0.2),
  AnchorPoint(0.5, 0.8),
];

AnchorResult _anchor({double? boardOffsetM}) => AnchorResult(
  points: _points,
  leftToMidDistanceM: 6.2,
  midToRightDistanceM: 3.1,
  runwayWidthM: 5.2,
  boardOffsetM: boardOffsetM,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the upload carries the site board offset', () {
    expect(_anchor(boardOffsetM: 1.89).toJson()['boardOffsetM'], 1.89);
  });

  test('without a board offset the upload is unchanged (server default 2.0 m)', () {
    expect(_anchor().toJson().containsKey('boardOffsetM'), isFalse);
  });

  test('choosing the take-off line keeps the board offset', () {
    final line = TakeoffBoardLine.fromJson({
      'points': [
        {'x': 0.8, 'y': 0.4},
        {'x': 0.81, 'y': 0.53},
      ],
      'source': 'manual',
    });
    expect(_anchor(boardOffsetM: 1.89).withTakeoffLine(line).boardOffsetM, 1.89);
  });

  test('a queued take keeps the board offset across an App restart', () {
    final snapshot = RecordingSnapshot(
      runSessionId: 'S1',
      runnerId: 'runner-1',
      recordedAt: DateTime(2026, 12, 14, 20, 38),
      cameraIndex: 0,
      cameraCount: 1,
      fps: 60,
      note: '',
      isLongJump: true,
      runningDirection: RunningDirection.auto,
      anchors: _anchor(boardOffsetM: 1.89),
    );
    final restored = RecordingSnapshot.fromJson(
      jsonDecode(jsonEncode(snapshot.toJson())) as Map<String, dynamic>,
    );
    expect(restored.anchors!.boardOffsetM, 1.89);
    final legacy = snapshot.toJson()..['anchors'].remove('boardOffsetM');
    expect(RecordingSnapshot.fromJson(legacy).anchors!.boardOffsetM, isNull);
  });

  test('a pending Local sync job keeps the board offset', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesLocalSyncJobStore();
    final request = AnalysisRequest(
      requestId: '11111111-1111-4111-8111-111111111111',
      runnerId: 'runner-1',
      date: DateTime.utc(2026, 12, 14),
      cameraCount: 1,
      fps: 60,
      isLongJump: true,
      videos: [
        AnalysisVideoInput(
          cameraIndex: 0,
          fps: 60,
          rotationDegrees: 90,
          frameWidth: 1920,
          frameHeight: 1080,
          path: '/documents/live.mov',
          anchors: _anchor(boardOffsetM: 1.89),
        ),
      ],
    );
    await store.save(PendingLocalSyncJob(request: request, bundlePath: '/results/bundle'));
    expect((await store.load())!.request.videos.single.anchors!.boardOffsetM, 1.89);
  });
}
