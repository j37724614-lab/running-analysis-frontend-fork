import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';

void _start(RecordHarness h, FakeAsync async, {String session = 's1', String runner = 'r1'}) {
  h.channel.fromServer('startRecording', {
    'scheduledStartTime': '2026-12-09T09:59:00.000Z',
    'recordingSessionId': session,
    'runnerId': runner,
  });
  async.flushMicrotasks();
}

void _stop(RecordHarness h, FakeAsync async, {String session = 's1'}) {
  h.channel.fromServer('stopRecording', {
    'scheduledStopTime': '2026-12-09T10:00:00.000Z',
    'slowNetworkMode': false,
    'pauseAutoUpload': false,
    'recordingSessionId': session,
    'missingCameraIndexes': <int>[],
  });
  async.flushMicrotasks();
}

void _cameraFailed(
  RecordHarness h,
  FakeAsync async, {
  String session = 's1',
  String reason = 'stopFailed',
}) {
  h.channel.fromServer('cameraFailed', {
    'recordingSessionId': session,
    'cameraIndex': 1,
    'reason': reason,
    'duringTake': false,
  });
  async.flushMicrotasks();
}

/// Every notice the record page is shown (it reacts to each change of `error`).
List<String> _notices(RecordHarness h) {
  final notices = <String>[];
  h.container.listen(recordControllerProvider.select((s) => s.error), (_, next) {
    if (next != null) notices.add(next);
  });
  return notices;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('a camera without a video of the take tells the room', () {
    test('a start that failed is reported with the take at once', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);

        h.controller.reportRecordingFailure('無法開始錄影', failure: RecordingFailure.startFailed);
        async.flushMicrotasks();

        final report = h.channel.sentData('syncReport').single;
        expect(report['recordingSessionId'], 's1');
        expect(report['failureReason'], 'startFailed');
        expect(h.state.status, RecordStatus.ready);
        h.container.dispose();
      });
    });

    test('a failure without a reason is only shown on this phone', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);

        h.controller.reportRecordingFailure('無法停止錄影');
        async.flushMicrotasks();

        expect(h.channel.sentData('syncReport'), isEmpty);
        h.container.dispose();
      });
    });

    test('a failure the dropped connection may have lost is sent again on rejoining', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        h.channel.dropFromServer();
        async.flushMicrotasks();
        h.controller.reportRecordingFailure('無法開始錄影', failure: RecordingFailure.startFailed);
        async.flushMicrotasks();

        async.elapse(const Duration(seconds: 1));

        final join = h.channel.sentData('joinRoom').single;
        expect(join['recordingSessionId'], 's1');
        expect(join['isRecording'], isFalse);
        expect(h.channel.sentData('syncReport').single['failureReason'], 'startFailed');
        h.container.dispose();
      });
    });

    test('a failure of an earlier take is not sent again with a later one', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        h.controller.reportRecordingFailure('無法開始錄影', failure: RecordingFailure.startFailed);
        _stop(h, async);
        _start(h, async, session: 's2');

        h.channel.dropFromServer();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 1));

        expect(h.channel.sentData('joinRoom').single['recordingSessionId'], 's2');
        expect(h.channel.sentData('syncReport'), isEmpty);
        h.container.dispose();
      });
    });
  });

  group('the room hears a camera failed', () {
    test('the host waiting for the take is told and can record again', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);
        _stop(h, async);
        expect(h.state.status, RecordStatus.uploading);
        final notices = _notices(h);

        _cameraFailed(h, async);

        expect(h.state.status, RecordStatus.ready);
        expect(notices, ['cameraFailed:2:stopFailed']);
        h.container.dispose();
      });
    });

    test('a camera waiting for the take stops waiting, without a notice', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        _stop(h, async);
        final notices = _notices(h);

        _cameraFailed(h, async, reason: 'uploadFailed');

        expect(h.state.status, RecordStatus.ready);
        expect(notices, isEmpty);
        h.container.dispose();
      });
    });

    test('a camera waiting for the next take keeps waiting for it', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        _stop(h, async);
        _cameraFailed(h, async);
        _start(h, async, session: 's2');
        _stop(h, async, session: 's2');
        expect(h.state.status, RecordStatus.uploading);

        _cameraFailed(h, async, reason: 'uploadFailed');

        expect(h.state.status, RecordStatus.uploading);
        h.container.dispose();
      });
    });

    test('a host recording the next take is told but keeps recording', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);
        _stop(h, async);
        h.controller.stopWaitingForUploads();
        _start(h, async, session: 's2');
        final notices = _notices(h);

        _cameraFailed(h, async, reason: 'uploadFailed');

        expect(h.state.status, RecordStatus.recording);
        expect(notices, ['cameraFailed:2:uploadFailed']);
        h.container.dispose();
      });
    });
  });

  group('the "all uploaded" notice of another take', () {
    test('arriving during the next take changes neither its status nor its athlete', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async, runner: 'athlete-a');
        _stop(h, async);
        h.controller.stopWaitingForUploads();
        _start(h, async, session: 's2', runner: 'athlete-b');

        h.channel.fromServer('uploadComplete', {
          'runSessionId': 's1',
          'runnerId': 'athlete-a',
          'isAllUploaded': true,
        });
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.recording);
        expect(h.state.runnerId, 'athlete-b');
        expect(h.state.isAllUploaded, isFalse);
        h.container.dispose();
      });
    });

    test('of this take still ends the wait', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);
        _stop(h, async);

        h.channel.fromServer('uploadComplete', {
          'runSessionId': 's1',
          'runnerId': 'r1',
          'isAllUploaded': true,
        });
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.ready);
        expect(h.state.isAllUploaded, isTrue);
        expect(h.state.sharedRunSessionId, 's1');
        h.container.dispose();
      });
    });
  });

  group('a camera back during the next take, still recording the one before', () {
    test('ends that video, keeps it for upload under its take, and sits this take out', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async, runner: 'athlete-a');
        h.channel.dropFromServer();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 1));
        expect(h.channel.sentData('joinRoom').single['recordingSessionId'], 's1');

        h.roomStatus(
          extra: {
            'recordingStatus': 'recording',
            'recording': {'recordingSessionId': 's2', 'runnerId': 'athlete-b'},
          },
        );
        async.flushMicrotasks();

        expect(h.state.queuedStopCount, 1);
        expect(h.state.stoppedTakeIncomplete, isTrue); // it runs into the next take
        expect(h.state.stoppedRecording?.runSessionId, 's1');
        expect(h.state.stoppedRecording?.runnerId, 'athlete-a');
        expect(h.state.status, RecordStatus.recording);
        expect(h.state.sittingOutTake, isTrue);
        expect(h.state.recordingSessionId, 's2');
        h.container.dispose();
      });
    });

    test('a camera back during the same take keeps recording it', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        h.channel.dropFromServer();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 1));

        h.roomStatus(
          extra: {
            'recordingStatus': 'recording',
            'recording': {'recordingSessionId': 's1'},
          },
        );
        async.flushMicrotasks();

        expect(h.state.queuedStopCount, 0);
        expect(h.state.sittingOutTake, isFalse);
        expect(h.state.recordingSessionId, 's1');
        h.container.dispose();
      });
    });
  });

  test('the host can stop waiting for the uploads, and only while waiting', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      _start(h, async);

      h.controller.stopWaitingForUploads();
      expect(h.state.status, RecordStatus.recording);

      _stop(h, async);
      h.controller.stopWaitingForUploads();
      expect(h.state.status, RecordStatus.ready);
      h.container.dispose();
    });
  });

  test('a message type this App does not know is ignored', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);

      h.channel.fromServer('somethingNewer', {'x': 1});
      async.flushMicrotasks();
      h.channel.fromServer('pong', {});
      async.flushMicrotasks();

      expect(h.state.status, RecordStatus.ready);
      h.container.dispose();
    });
  });
}
