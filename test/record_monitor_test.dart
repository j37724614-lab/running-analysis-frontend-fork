import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/leave_room_warning.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

import 'helpers/fake_record_channel.dart';

/// Joins room 123 as a monitor and lets the server confirm it.
void _joinAsMonitor(RecordHarness h, FakeAsync async, {Map<String, dynamic> extra = const {}}) {
  h.controller.joinRoomAsMonitor('123');
  async.flushMicrotasks();
  h.channel.fromServer('roomStatus', {
    'roomId': '123',
    'expectedCameraCount': 2,
    'myMemberId': 'tablet',
    'members': [
      {'id': 'host', 'cameraIndex': null, 'isMaster': true, 'isReady': true},
      {'id': 'cam', 'cameraIndex': 1, 'isMaster': false, 'isReady': true},
      {'id': 'tablet', 'cameraIndex': null, 'isMaster': false, 'isMonitor': true, 'isReady': true},
    ],
    ...extra,
  });
  async.flushMicrotasks();
}

void main() {
  test('a monitor joins without a camera position and says it only watches', () {
    fakeAsync((async) {
      final h = RecordHarness();
      _joinAsMonitor(h, async);

      final join = h.channel.sentData('joinRoom').single;
      expect(join['isMonitor'], isTrue);
      expect(join['cameraIndex'], isNull);
      expect(h.state.role, RecordRole.monitor);
      expect(h.state.myCameraIndex, isNull);
      expect(h.state.status, RecordStatus.ready);
      expect(h.state.members.last.isMonitor, isTrue);
      h.container.dispose();
    });
  });

  test('a monitor keeps the cameras\' previews', () {
    fakeAsync((async) {
      final h = RecordHarness();
      _joinAsMonitor(h, async);
      h.channel.fromServer('cameraPreview', {'cameraIndex': 1, 'image': 'AAAA'});
      async.flushMicrotasks();

      expect(h.state.cameraPreviews.keys, [1]);
      h.container.dispose();
    });
  });

  test('a monitor sends no preview of its own', () {
    fakeAsync((async) {
      final h = RecordHarness();
      _joinAsMonitor(h, async);
      h.controller.sendCameraPreview('AAAA');

      expect(h.channel.sentData('cameraPreview'), isEmpty);
      h.container.dispose();
    });
  });

  test('a monitor that joins during a take follows it without sitting it out', () {
    fakeAsync((async) {
      final h = RecordHarness();
      _joinAsMonitor(
        h,
        async,
        extra: {
          'recordingStatus': 'recording',
          'recording': {'recordingSessionId': 's1'},
        },
      );

      expect(h.state.status, RecordStatus.recording);
      expect(h.state.sittingOutTake, isFalse);
      expect(h.state.recordingSessionId, 's1');
      h.container.dispose();
    });
  });

  test('a monitor is told when a camera has no video of a take', () {
    fakeAsync((async) {
      final h = RecordHarness();
      _joinAsMonitor(h, async);
      h.channel.fromServer('cameraFailed', {
        'recordingSessionId': 's1',
        'cameraIndex': 1,
        'reason': 'startFailed',
      });
      async.flushMicrotasks();

      expect(h.state.error, 'cameraFailed:2:startFailed');
      h.container.dispose();
    });
  });

  test('after a drop a monitor rejoins as a monitor', () {
    fakeAsync((async) {
      final h = RecordHarness();
      _joinAsMonitor(h, async);
      h.channel.dropFromServer();
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 1));

      final rejoin = h.channel.sentData('joinRoom').single;
      expect(rejoin['isMonitor'], isTrue);
      expect(rejoin['isMaster'], isFalse);
      expect(rejoin['cameraIndex'], isNull);
      h.container.dispose();
    });
  });

  test('a monitor given control hosts the room', () {
    fakeAsync((async) {
      final h = RecordHarness();
      _joinAsMonitor(h, async);
      h.controller.requestControl();
      h.channel.fromServer('controlGranted', {});
      async.flushMicrotasks();

      expect(h.state.role, RecordRole.master);
      expect(h.state.isRecordingEnabled, isFalse);
      h.container.dispose();
    });
  });

  test('a host that filmed nothing watches as a monitor after handing over control', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      h.channel.fromServer('controlRevoked', {});
      async.flushMicrotasks();

      expect(h.state.role, RecordRole.monitor);
      h.container.dispose();
    });
  });

  test('a camera that hands over control stays a camera', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.channel.fromServer('controlRevoked', {});
      async.flushMicrotasks();

      expect(h.state.role, RecordRole.slave);
      h.container.dispose();
    });
  });

  group('sendsCameraPreview', () {
    final monitor = RecordMember(id: 'tablet', isMonitor: true);

    test('a camera sends its preview', () {
      expect(sendsCameraPreview(RecordState(role: RecordRole.slave, myCameraIndex: 0)), isTrue);
    });

    test('a filming host sends its preview only while a monitor watches', () {
      final host = RecordState(role: RecordRole.master, myCameraIndex: 0, isRecordingEnabled: true);
      expect(sendsCameraPreview(host), isFalse);
      expect(sendsCameraPreview(host.copyWith(members: [monitor])), isTrue);
    });

    test('a phone without a camera sends nothing', () {
      expect(sendsCameraPreview(RecordState(role: RecordRole.monitor)), isFalse);
      expect(sendsCameraPreview(RecordState(role: RecordRole.master, members: [monitor])), isFalse);
    });
  });

  test('leaving as a monitor during an upload warns of no missing video', () {
    expect(
      leaveRoomWarnings(RecordState(role: RecordRole.monitor, status: RecordStatus.uploading)),
      isEmpty,
    );
  });
}
