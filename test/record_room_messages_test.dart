import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/camera_specs/camera_specs.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';

final _anchor = AnchorResult(
  points: [for (var i = 0; i < 6; i++) AnchorPoint(0.1 * i, 0.5)],
  leftToMidDistanceM: 6.2,
  midToRightDistanceM: 3.1,
  runwayWidthM: 5.2,
);

/// The types this phone sent on its current connection, in order.
List<String> _sentTypes(RecordHarness h) => [
  for (final message in h.channel.sent) message['type'] as String,
];

void _receive(
  FakeAsync async,
  RecordHarness h,
  String type, [
  Map<String, dynamic> data = const {},
]) {
  h.channel.fromServer(type, data);
  async.flushMicrotasks();
}

/// Runs [body] with a phone that is camera 2 of room 123.
void _asCamera(void Function(FakeAsync async, RecordHarness h) body) => fakeAsync((async) {
  final h = RecordHarness();
  h.joinAsCamera(async);
  body(async, h);
  h.container.dispose();
});

/// Runs [body] with a phone that is the host of room 123.
void _asHost(void Function(FakeAsync async, RecordHarness h) body) => fakeAsync((async) {
  final h = RecordHarness();
  h.hostRoom(async);
  body(async, h);
  h.container.dispose();
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('what a phone tells the room, in order', () {
    /// A long jump's pit camera, held sideways, with its anchors set and its specs known.
    RecordHarness joinedPitCamera(FakeAsync async) {
      final h = RecordHarness();
      h.controller.setAnchor(_anchor);
      h.controller.updatePhysicallyReady(true);
      h.controller.reportCameraSpecs(const CameraSpecs(width: 1920, height: 1080, fps: 60));
      h.controller.joinRoom('123', 1);
      async.flushMicrotasks();
      h.roomStatus(extra: {'isLongJump': true});
      async.flushMicrotasks();
      return h;
    }

    test('on joining', () {
      fakeAsync((async) {
        final h = joinedPitCamera(async);
        expect(_sentTypes(h), ['joinRoom', 'takeoffLineLock', 'updateCameraInfo', 'sync']);
        h.container.dispose();
      });
    });

    test('on coming back after a lost connection', () {
      fakeAsync((async) {
        final h = joinedPitCamera(async);
        h.controller.reportAnchorMoved(3);
        async.flushMicrotasks();
        h.channel.dropFromServer();
        async.elapse(const Duration(seconds: 1));
        h.roomStatus(extra: {'isLongJump': true});
        async.flushMicrotasks();
        expect(_sentTypes(h), [
          'joinRoom',
          'takeoffLineLock',
          'sync',
          'updateCameraInfo',
          'updateReady',
          'anchorShift',
          'takeoffLineLock',
        ]);
        expect(h.channel.sentData('updateReady').single, {'isReady': true});
        expect(h.channel.sentData('anchorShift').single, {'driftDegrees': 3.0});
        h.container.dispose();
      });
    });

    test('nothing more on a room status that changes nothing', () {
      fakeAsync((async) {
        final h = joinedPitCamera(async);
        final members = {
          'isLongJump': true,
          'members': [
            {'id': 'host', 'cameraIndex': null, 'isMaster': true},
            {'id': 'cam', 'cameraIndex': 1, 'takeoffLineLocked': false},
          ],
        };
        final before = _sentTypes(h).length;
        h.roomStatus(extra: members);
        async.flushMicrotasks();
        expect(_sentTypes(h).length, before);
        h.container.dispose();
      });
    });

    test('the take-off line only when its report changes', () {
      fakeAsync((async) {
        final h = joinedPitCamera(async);
        final before = h.channel.sentData('takeoffLineLock').length;
        h.controller.setNote('windy');
        h.controller.setCameraZoom(0.5);
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').length, before);
        h.controller.invalidateCameraCalibration(); // no anchors: still "not locked"
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').length, before);
        h.container.dispose();
      });
    });
  });

  group('room status', () {
    test('switching to record-only says again whether this camera is ready', () {
      _asCamera((async, h) {
        h.controller.updatePhysicallyReady(true); // sideways, but without anchors
        async.flushMicrotasks();
        expect(h.channel.sentData('updateReady').last, {'isReady': false});
        h.roomStatus(extra: {'recordOnly': true});
        async.flushMicrotasks();
        expect(h.state.recordOnly, isTrue);
        expect(h.channel.sentData('updateReady').last, {'isReady': true});
      });
    });

    test('does not change the mode of a running take', () {
      _asCamera((async, h) {
        _receive(async, h, 'startRecording', {'isLongJump': true, 'recordingSessionId': 'take'});
        h.roomStatus(extra: {'recordOnly': true, 'isLongJump': false});
        async.flushMicrotasks();
        expect(h.state.status, RecordStatus.recording);
        expect(h.state.recordOnly, isFalse);
        expect(h.state.isLongJump, isTrue);
      });
    });
  });

  group('a take', () {
    test('starts with everything the host chose', () {
      _asCamera((async, h) {
        _receive(async, h, 'levelAlert', {
          'cameraIndex': 1,
          'driftDegrees': 6,
          'isRecording': true,
        });
        expect(h.state.cameraLevelShifts, {1: 6.0});
        _receive(async, h, 'startRecording', {
          'recordingSessionId': 'take',
          'runnerId': 'r1',
          'runnerName': 'A',
          'fps': 120,
          'note': 'second try',
          'isLongJump': true,
          'recordOnly': true,
          'runningDirection': 'left_to_right',
          'analysisMode': 'local',
        });
        final s = h.state;
        expect(s.status, RecordStatus.recording);
        expect((s.recordingSessionId, s.runnerId, s.runnerName), ('take', 'r1', 'A'));
        expect((s.fps, s.note, s.runningDirection), (120, 'second try', 'left_to_right'));
        expect((s.isLongJump, s.recordOnly, s.analysisMode), (true, true, AnalysisMode.local));
        expect(s.cameraLevelShifts, isEmpty);
        expect(s.recordedAt, isNotNull);
      });
    });

    test('falls back on what the host left out, and keeps an unknown analysis mode out', () {
      _asCamera((async, h) {
        _receive(async, h, 'startRecording', {'analysisMode': 'from-the-future'});
        final s = h.state;
        expect((s.fps, s.note, s.isLongJump, s.recordOnly), (60, '', false, false));
        expect(s.analysisMode, AnalysisMode.server);
      });
    });

    test('is over only when every video of it is uploaded', () {
      _asCamera((async, h) {
        _receive(async, h, 'startRecording', {'recordingSessionId': 'take'});
        _receive(async, h, 'stopRecording');
        expect(h.state.status, RecordStatus.uploading);

        _receive(async, h, 'uploadComplete', {'runSessionId': 'take', 'isAllUploaded': false});
        expect(h.state.status, RecordStatus.uploading);
        expect((h.state.sharedRunSessionId, h.state.isAllUploaded), ('take', false));

        _receive(async, h, 'uploadComplete', {
          'runSessionId': 'take',
          'runnerId': 'r1',
          'isAllUploaded': true,
        });
        expect(h.state.status, RecordStatus.ready);
        expect((h.state.runnerId, h.state.isAllUploaded), ('r1', true));
      });
    });

    test('a camera moved between takes raises no alert', () {
      _asHost((async, h) {
        _receive(async, h, 'levelAlert', {'cameraIndex': 1, 'driftDegrees': 9});
        expect(h.state.levelAlert, isNull);
        _receive(async, h, 'levelAlert', {
          'cameraIndex': 1,
          'driftDegrees': 9,
          'isRecording': true,
        });
        expect(h.state.levelAlert?.driftDegrees, 9);
      });
    });
  });

  group('control of the room', () {
    test('the host is asked, and answers', () {
      _asHost((async, h) {
        _receive(async, h, 'controlRequest', {'requesterId': 'cam'});
        expect(h.state.pendingControlRequestFrom, 'cam');
        h.controller.respondControlRequest('cam', true);
        async.flushMicrotasks();
        expect(h.state.pendingControlRequestFrom, isNull);
        expect(h.channel.sentData('respondControlRequest').single, {
          'requesterId': 'cam',
          'agree': true,
        });
      });
    });

    test('a refused request ends the wait and says why', () {
      _asCamera((async, h) {
        h.controller.requestControl();
        async.flushMicrotasks();
        expect(h.state.isWaitingForControlApproval, isTrue);
        _receive(async, h, 'controlRejected');
        expect(h.state.isWaitingForControlApproval, isFalse);
        expect(h.state.error, 'controlDenied');
      });
    });

    test('a granted request makes this phone the host', () {
      _asCamera((async, h) {
        h.controller.requestControl();
        _receive(async, h, 'controlGranted');
        expect(h.state.role, RecordRole.master);
        expect(h.state.isWaitingForControlApproval, isFalse);
      });
    });

    test('a host that lost control films on, or only watches', () {
      _asHost((async, h) {
        _receive(async, h, 'controlRevoked');
        expect(h.state.role, RecordRole.monitor);
      });
      _asHost((async, h) {
        h.controller.toggleMasterRecording(true, 0);
        async.flushMicrotasks();
        expect(h.channel.sentData('joinRoom').single, {
          'roomId': '123',
          'cameraIndex': 0,
          'isMaster': true,
          'deviceName': '',
        });
        _receive(async, h, 'controlRevoked');
        expect(h.state.role, RecordRole.slave);
        expect(h.state.isRecordingEnabled, isFalse);
      });
    });
  });

  test('a connection that fails before the room answers is reported', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.controller.createRoom(2);
      async.flushMicrotasks();
      h.channel.failWithError();
      async.flushMicrotasks();
      expect(h.state.status, RecordStatus.idle);
      expect(h.state.isReconnecting, isFalse);
      expect(h.state.error, contains('network unreachable'));
      h.container.dispose();
    });
  });
}
