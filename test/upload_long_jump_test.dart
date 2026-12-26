import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/entities/upload_seperately_request.dart';
import 'package:frontend/entities/upload_seperately_status.dart';
import 'package:frontend/feature/upload/upload_controller.dart';

/// Records the long-jump flag that reaches the backend.
class _RecordingBackend extends FakeBackendRepo {
  final List<bool> uploadAllLongJump = [];
  final List<bool> uploadSeperatelyLongJump = [];
  final List<String> runningDirections = [];

  @override
  Future<String> uploadAllInfo(
    String runnerId,
    DateTime date,
    int cameraCount,
    int fps,
    String note,
    bool isLongJump,
    List<Map<String, dynamic>> videos, {
    String? comparisonGroupId,
    String runningDirection = RunningDirection.auto,
  }) async {
    uploadAllLongJump.add(isLongJump);
    runningDirections.add(runningDirection);
    return 'session-all';
  }

  @override
  Future<UploadSeperatelyStatus> uploadSeperatelyNew(
    NewRunSession session,
    CameraVideo video,
  ) async {
    uploadSeperatelyLongJump.add(session.isLongJump);
    runningDirections.add(session.runningDirection);
    return UploadSeperatelyStatus(
      runnerId: session.runnerId,
      runSessionId: 'session-sep',
      unuploadedCameraIndexes: [1],
      isAllUploaded: false,
    );
  }
}

NewRunSession _session({bool isLongJump = true, String runningDirection = RunningDirection.auto}) =>
    NewRunSession(
      runnerId: 'runner-1',
      date: DateTime(2026, 12, 10, 9),
      cameraCount: 2,
      fps: 60,
      note: '',
      isLongJump: isLongJump,
      runningDirection: runningDirection,
    );

void main() {
  late _RecordingBackend backend;
  late UploadController controller;

  setUp(() {
    backend = _RecordingBackend();
    controller = UploadController(backend: backend, onUploadCompleted: (_, _) {});
  });

  tearDown(() => controller.dispose());

  for (final isLongJump in [true, false]) {
    test('upload-all forwards isLongJump=$isLongJump to the backend', () async {
      await controller.uploadAllInfo(
        'runner-1',
        DateTime(2026, 10, 3),
        const TimeOfDay(hour: 9, minute: 0),
        1,
        60,
        '',
        isLongJump,
        const [],
      );

      expect(backend.uploadAllLongJump, [isLongJump]);
    });

    test('upload-separately (new session) forwards isLongJump=$isLongJump', () async {
      await controller.uploadSeperatelyNew(
        _session(isLongJump: isLongJump),
        const CameraVideo(cameraIndex: 0, tempVideoId: 'temp-video-0', anchors: null),
      );

      expect(backend.uploadSeperatelyLongJump, [isLongJump]);
    });
  }

  test('both upload paths forward the chosen 跑步方向, auto when none is chosen', () async {
    final date = DateTime(2026, 12, 10);
    const time = TimeOfDay(hour: 9, minute: 0);
    await controller.uploadAllInfo('runner-1', date, time, 1, 60, '', true, const []);
    await controller.uploadAllInfo(
      'runner-1',
      date,
      time,
      1,
      60,
      '',
      true,
      const [],
      runningDirection: RunningDirection.rightToLeft,
    );
    await controller.uploadSeperatelyNew(
      _session(runningDirection: RunningDirection.leftToRight),
      const CameraVideo(cameraIndex: 0, tempVideoId: '0123abcd_cam1', anchors: null),
    );

    expect(backend.runningDirections, [
      RunningDirection.auto,
      RunningDirection.rightToLeft,
      RunningDirection.leftToRight,
    ]);
  });
}
