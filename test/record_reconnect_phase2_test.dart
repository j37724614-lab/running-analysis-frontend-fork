import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';

const _stopTime = '2026-12-08T10:00:00.000Z';

Map<String, dynamic> _stop({List<int> missing = const []}) => {
  'scheduledStopTime': _stopTime,
  'slowNetworkMode': false,
  'pauseAutoUpload': false,
  'missingCameraIndexes': missing,
};

Map<String, dynamic> _idle({Map<String, dynamic>? lastStop}) => {
  'recordingStatus': 'idle',
  'recording': null,
  'lastStop': lastStop,
};

Map<String, dynamic> _recording({String session = 's1'}) => {
  'recordingStatus': 'recording',
  'recording': {'recordingSessionId': session},
  'lastStop': null,
};

void _start(RecordHarness h, FakeAsync async, {String session = 's1'}) {
  h.channel.fromServer('startRecording', {
    'scheduledStartTime': '2026-12-08T09:59:00.000Z',
    'recordingSessionId': session,
    'runnerId': 'r1',
  });
  async.flushMicrotasks();
}

/// Drops the connection and lets the phone open a new one (not yet confirmed by the server).
void _dropAndReconnect(RecordHarness h, FakeAsync async) {
  h.channel.dropFromServer();
  async.elapse(const Duration(seconds: 1));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('a phone that was away catches up with the room', () {
    test('a camera that missed the stop stops when it is back', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        _dropAndReconnect(h, async);

        h.roomStatus(
          myId: 'cam-again',
          extra: _idle(lastStop: _stop()),
        );
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.uploading);
        expect(h.controller.scheduledStopTime, DateTime.parse(_stopTime));
        expect(h.state.stoppedRecording?.runSessionId, 's1');
        h.container.dispose();
      });
    });

    test('after a server restart a recording phone stops right away', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        _dropAndReconnect(h, async);

        h.roomStatus(myId: 'cam-again', extra: _idle());
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.uploading);
        expect(h.controller.scheduledStopTime, isNull);
        h.container.dispose();
      });
    });

    test('tells the room whether it is still recording when it rejoins', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        _dropAndReconnect(h, async);

        expect(h.channel.sentData('joinRoom').single['isRecording'], isTrue);
        h.container.dispose();
      });
    });

    test('a phone that joins during a take sits it out and follows its stop', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.joinRoom('123', 1);
        async.flushMicrotasks();
        h.roomStatus(extra: _recording());
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.recording);
        expect(h.state.sittingOutTake, isTrue);

        h.channel.fromServer('stopRecording', _stop());
        async.flushMicrotasks();
        expect(h.state.status, RecordStatus.ready);
        expect(h.state.sittingOutTake, isFalse);
        expect(h.state.stoppedRecording, isNull);
        expect(h.state.queuedStopCount, 0);
        h.container.dispose();
      });
    });

    test('a phone that comes back during a take it missed sits it out', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _dropAndReconnect(h, async);

        h.roomStatus(myId: 'cam-again', extra: _recording());
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.recording);
        expect(h.state.sittingOutTake, isTrue);
        h.container.dispose();
      });
    });

    test('a phone sitting out a take tells the room it is not recording when it rejoins', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.joinRoom('123', 1);
        async.flushMicrotasks();
        h.roomStatus(extra: _recording());
        async.flushMicrotasks();
        _dropAndReconnect(h, async);

        expect(h.channel.sentData('joinRoom').single['isRecording'], isFalse);
        h.container.dispose();
      });
    });

    test('a camera that failed to start does not sit out on a later room update', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        h.controller.reportRecordingFailure('camera failed');

        h.roomStatus(extra: _recording());
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.ready);
        expect(h.state.sittingOutTake, isFalse);
        h.container.dispose();
      });
    });
  });

  group('a take without every camera', () {
    test('the host is told which cameras have no video and the room is free again', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);

        h.channel.fromServer('stopRecording', _stop(missing: [0, 1]));
        async.flushMicrotasks();

        expect(h.state.error, 'missingCameras:1,2');
        expect(h.state.status, RecordStatus.ready);
        h.container.dispose();
      });
    });

    test('a camera keeps its video in the queue instead of waiting for the analysis', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);

        h.channel.fromServer('stopRecording', _stop(missing: [0]));
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.ready);
        expect(h.state.queuedStopCount, 1);
        expect(h.state.stoppedRecording?.runSessionId, 's1');
        expect(h.state.stoppedTakeIncomplete, isTrue);
        expect(h.state.error, isNull);
        h.container.dispose();
      });
    });

    test('only that take is incomplete: the next one with every camera is not', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        h.channel.fromServer('stopRecording', _stop(missing: [0]));
        async.flushMicrotasks();

        _start(h, async, session: 's2');
        h.channel.fromServer('stopRecording', _stop());
        async.flushMicrotasks();

        expect(h.state.stoppedRecording?.runSessionId, 's2');
        expect(h.state.stoppedTakeIncomplete, isFalse);
        h.container.dispose();
      });
    });
  });

  group('a host that stops while disconnected', () {
    test('sends the stop again once it is back in the room', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);
        h.channel.dropFromServer();
        async.flushMicrotasks();
        h.controller.stopRecording();
        async.elapse(const Duration(seconds: 1));

        h.roomStatus(myId: 'host-2', iAmMaster: true, extra: _recording());
        async.flushMicrotasks();

        expect(h.channel.sentData('stopRecording'), hasLength(1));
        h.container.dispose();
      });
    });

    test('does not send it again when the room already stopped', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);
        h.controller.stopRecording();
        async.flushMicrotasks();
        _dropAndReconnect(h, async);

        h.roomStatus(
          myId: 'host-2',
          iAmMaster: true,
          extra: _idle(lastStop: _stop()),
        );
        async.flushMicrotasks();

        expect(h.channel.sentData('stopRecording'), isEmpty);
        expect(h.state.status, RecordStatus.uploading);
        h.container.dispose();
      });
    });

    test('also when it sat the take out', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.createRoom(2);
        async.flushMicrotasks();
        h.roomStatus(myId: 'host-1', iAmMaster: true, extra: _recording());
        async.flushMicrotasks();
        expect(h.state.sittingOutTake, isTrue);
        h.channel.dropFromServer();
        async.flushMicrotasks();
        h.controller.stopRecording();
        async.elapse(const Duration(seconds: 1));

        h.roomStatus(myId: 'host-2', iAmMaster: true, extra: _recording());
        async.flushMicrotasks();

        expect(h.channel.sentData('stopRecording'), hasLength(1));
        h.container.dispose();
      });
    });

    test('does not stop a later take', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);
        h.channel.dropFromServer();
        async.flushMicrotasks();
        h.controller.stopRecording();
        async.elapse(const Duration(seconds: 1));

        h.roomStatus(
          myId: 'host-2',
          iAmMaster: true,
          extra: _recording(session: 's2'),
        );
        async.flushMicrotasks();

        expect(h.channel.sentData('stopRecording'), isEmpty);
        h.container.dispose();
      });
    });
  });

  group('a room that is gone after a server restart', () {
    test('a camera keeps trying to rejoin it', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _dropAndReconnect(h, async);

        h.channel.fromServer('error', {'message': '找不到房間: 123', 'code': 'roomNotFound'});
        async.flushMicrotasks();
        expect(h.state.isReconnecting, isTrue);
        expect(h.state.roomId, '123');
        expect(h.state.error, isNull);

        final attempts = h.channels.length;
        async.elapse(const Duration(seconds: 5));
        expect(h.channels.length, attempts + 1);
        expect(h.channel.sentData('joinRoom').single['roomId'], '123');
        h.container.dispose();
      });
    });

    test('the host opens it again under the same number with its settings', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        h.controller.toggleMasterRecording(true, 0);
        h.controller.setSlowNetworkMode(slowNetworkMode: true, pauseAutoUpload: true);
        async.flushMicrotasks();
        _dropAndReconnect(h, async);

        h.channel.fromServer('error', {'message': '找不到房間: 123', 'code': 'roomNotFound'});
        async.flushMicrotasks();
        final create = h.channel.sentData('createRoom').single;
        expect(create['roomId'], '123');
        expect(create['expectedCameraCount'], 2);

        // the new room starts with the server's defaults
        h.roomStatus(myId: 'host-2', iAmMaster: true, extra: {'slowNetworkMode': false});
        async.flushMicrotasks();
        expect(h.state.isReconnecting, isFalse);
        expect(h.channel.sentData('setSlowNetworkMode').single, {
          'slowNetworkMode': true,
          'pauseAutoUpload': true,
        });
        // the host's camera joins the new room after it is created
        final afterCreate = h.channel.sent.skipWhile((m) => m['type'] != 'createRoom');
        final join = afterCreate.where((m) => m['type'] == 'joinRoom').single['data'] as Map;
        expect((join['cameraIndex'], join['isMaster']), (0, true));
        expect(join['deviceName'], h.controller.deviceName); // the host's name stays in the list

        // only once: the next rejoin finds the room as the host left it
        _dropAndReconnect(h, async);
        h.roomStatus(myId: 'host-3', iAmMaster: true, extra: {'slowNetworkMode': true});
        async.flushMicrotasks();
        expect(h.channel.sentData('setSlowNetworkMode'), isEmpty);
        expect(h.channel.sentData('joinRoom'), hasLength(1));
        h.container.dispose();
      });
    });
  });

  group('a host whose App closed goes back to its room', () {
    test('when the record page opens again', () {
      fakeAsync((async) {
        final before = RecordHarness();
        before.hostRoom(async);
        final deviceId = before.channel.sentData('createRoom').single['deviceId'];
        before.container.dispose();

        final h = RecordHarness();
        h.controller.resumeLastHostRoom();
        async.flushMicrotasks();
        expect(h.state.roomId, '123');
        expect(h.state.isReconnecting, isTrue);
        async.elapse(const Duration(seconds: 1));

        final join = h.channel.sentData('joinRoom').single;
        expect((join['roomId'], join['isMaster'], join['deviceId']), ('123', true, deviceId));
        h.container.dispose();
      });
    });

    test('unless the phone is already joining a room', () {
      fakeAsync((async) {
        final before = RecordHarness();
        before.hostRoom(async);
        before.container.dispose();

        final h = RecordHarness();
        h.controller.resumeLastHostRoom();
        h.controller.joinRoom('456', 0);
        async.elapse(const Duration(seconds: 5));

        expect(h.state.roomId, '456');
        expect(h.state.role, RecordRole.slave);
        expect(h.channels, hasLength(1));
        h.container.dispose();
      });
    });

    test('but not after an hour', () {
      fakeAsync((async) {
        SharedPreferences.setMockInitialValues({
          'record_last_host_room': jsonEncode({
            'roomId': '123',
            'expectedCameraCount': 2,
            'deviceId': 'abc',
            'savedAt': DateTime.now().subtract(const Duration(minutes: 61)).toIso8601String(),
          }),
        });
        final h = RecordHarness();
        h.controller.resumeLastHostRoom();
        async.elapse(const Duration(seconds: 5));
        expect(h.channels, isEmpty);
        expect(h.state.status, RecordStatus.idle);
        h.container.dispose();
      });
    });

    void expectNoRoomToResume(FakeAsync async) {
      final h = RecordHarness();
      h.controller.resumeLastHostRoom();
      async.elapse(const Duration(seconds: 5));
      expect(h.channels, isEmpty);
      h.container.dispose();
    }

    test('not a room it left', () {
      fakeAsync((async) {
        final before = RecordHarness();
        before.hostRoom(async);
        before.controller.leaveRoom();
        async.flushMicrotasks();
        before.container.dispose();
        expectNoRoomToResume(async);
      });
    });

    test('not a room it gave up rejoining', () {
      fakeAsync((async) {
        final before = RecordHarness();
        before.hostRoom(async);
        before.refuseConnections = true;
        before.channel.dropFromServer();
        async.elapse(const Duration(minutes: 16));
        before.container.dispose();
        expectNoRoomToResume(async);
      });
    });

    test('not a room it handed over', () {
      fakeAsync((async) {
        final before = RecordHarness();
        before.hostRoom(async);
        before.channel.fromServer('controlRevoked', {});
        async.flushMicrotasks();
        before.container.dispose();
        expectNoRoomToResume(async);
      });
    });

    test('not a room it only joined as a camera', () {
      fakeAsync((async) {
        final before = RecordHarness();
        before.joinAsCamera(async);
        before.container.dispose();
        expectNoRoomToResume(async);
      });
    });
  });
}
