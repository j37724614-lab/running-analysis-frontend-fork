import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_only_filename.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room_readiness.dart';

import 'helpers/fake_record_channel.dart';

void main() {
  group('recordOnlyFilename', () {
    final at = DateTime(2026, 12, 18, 10, 35, 12);

    test('names the camera, the phone, the runner and the time', () {
      expect(
        recordOnlyFilename(cameraIndex: 1, recordedAt: at, deviceName: '左側 i17', runnerName: '王小明'),
        '純錄影_相機2_左側_i17_王小明_20261218-103512.mp4',
      );
    });

    test('leaves out what is missing and keeps characters files cannot hold out', () {
      expect(
        recordOnlyFilename(cameraIndex: 0, recordedAt: at, runnerName: ' a/b ', extension: 'webm'),
        '純錄影_相機1_a_b_20261218-103512.webm',
      );
    });
  });

  group('readiness', () {
    final sideways = RecordState(isPhysicallyReady: true);

    test('a record-only camera is ready without anchors', () {
      expect(sideways.cameraIsReady, isFalse);
      expect(sideways.copyWith(recordOnly: true).cameraIsReady, isTrue);
    });

    test('it still has to be held sideways', () {
      expect(RecordState(recordOnly: true).cameraIsReady, isFalse);
    });

    test('a filming host in a record-only room is not held up by anchors', () {
      final host = sideways.copyWith(
        role: RecordRole.master,
        isRecordingEnabled: true,
        myCameraIndex: 0,
        expectedCameraCount: 1,
      );
      expect(RoomReadiness(host).isHostNotReady, isTrue);
      expect(RoomReadiness(host.copyWith(recordOnly: true)).isHostNotReady, isFalse);
    });
  });

  test('the host switches the room to record-only', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      h.controller.setRecordOnly(true);
      async.flushMicrotasks();

      expect(h.state.recordOnly, isTrue);
      expect(h.channel.sentData('setRecordOnly').single, {'recordOnly': true});
      h.container.dispose();
    });
  });

  test('a camera cannot switch the room', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.controller.setRecordOnly(true);
      async.flushMicrotasks();

      expect(h.state.recordOnly, isFalse);
      expect(h.channel.sentData('setRecordOnly'), isEmpty);
      h.container.dispose();
    });
  });

  test('a camera learns the room is record-only and reports itself ready without anchors', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.controller.updatePhysicallyReady(true);
      h.channel.sent.clear();

      h.roomStatus(extra: {'recordOnly': true});
      async.flushMicrotasks();

      expect(h.state.recordOnly, isTrue);
      expect(h.channel.sentData('updateReady').last, {'isReady': true});
      h.container.dispose();
    });
  });

  test('a record-only start needs no runner and sends no analysis check', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      h.controller.setRecordOnly(true);
      h.controller.startRecording();
      async.flushMicrotasks();

      expect(h.channel.sentData('startRecording'), hasLength(1));
      expect(h.state.error, isNull);
      h.container.dispose();
    });
  });

  test('a record-only take frees the room at the stop and keeps the video on the phone', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.channel.fromServer('startRecording', {
        'scheduledStartTime': DateTime.now().toUtc().toIso8601String(),
        'recordingSessionId': 's1',
        'recordOnly': true,
      });
      async.flushMicrotasks();
      expect(h.state.recordOnly, isTrue);

      h.channel.fromServer('stopRecording', {
        'scheduledStopTime': DateTime.now().toUtc().toIso8601String(),
        'missingCameraIndexes': [],
      });
      async.flushMicrotasks();

      expect(h.state.status, RecordStatus.ready);
      expect(h.state.queuedStopCount, 1);
      expect(h.state.stoppedTakeRecordOnly, isTrue);
      h.container.dispose();
    });
  });

  test('the mode of a running take does not change before it stops', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.channel.fromServer('startRecording', {'recordingSessionId': 's1', 'recordOnly': true});
      async.flushMicrotasks();
      h.roomStatus(extra: {'recordOnly': false, 'recordingStatus': 'recording'});
      async.flushMicrotasks();

      expect(h.state.recordOnly, isTrue);
      h.container.dispose();
    });
  });

  test('a host is told which cameras have no video of a record-only take', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      h.controller.setRecordOnly(true);
      h.channel.fromServer('startRecording', {'recordingSessionId': 's1', 'recordOnly': true});
      async.flushMicrotasks();
      h.channel.fromServer('stopRecording', {
        'missingCameraIndexes': [1],
      });
      async.flushMicrotasks();

      expect(h.state.error, 'recordOnlyMissing:2');
      expect(h.state.status, RecordStatus.ready);
      h.container.dispose();
    });
  });
}
