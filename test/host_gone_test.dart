import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/widget/host_gone_banner.dart';

import 'helpers/fake_record_channel.dart';

/// The room as the server sends it once the host is gone: only this camera is left.
void _hostLeft(RecordHarness h, FakeAsync async, {Map<String, dynamic> extra = const {}}) {
  h.channel.fromServer('roomStatus', {
    'roomId': '123',
    'expectedCameraCount': 2,
    'myMemberId': 'cam',
    'members': [
      {'id': 'cam', 'cameraIndex': 1, 'isMaster': false, 'isReady': true},
    ],
    ...extra,
  });
  async.flushMicrotasks();
}

void main() {
  test('a camera is told once the room has had no host for 10 seconds', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      _hostLeft(h, async);

      async.elapse(const Duration(seconds: 9));
      expect(h.state.hostGone, isFalse);
      async.elapse(const Duration(seconds: 1));
      expect(h.state.hostGone, isTrue);
      h.container.dispose();
    });
  });

  test('a host back within 10 seconds (a dropped connection) tells nobody', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      _hostLeft(h, async);
      async.elapse(const Duration(seconds: 5));
      h.roomStatus();
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 10));
      expect(h.state.hostGone, isFalse);
      h.container.dispose();
    });
  });

  test('the notice ends when a host is back', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      _hostLeft(h, async);
      async.elapse(const Duration(seconds: 10));
      expect(h.state.hostGone, isTrue);

      h.roomStatus();
      async.flushMicrotasks();
      expect(h.state.hostGone, isFalse);
      h.container.dispose();
    });
  });

  test('the notice ends when this phone takes control', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      _hostLeft(h, async);
      async.elapse(const Duration(seconds: 10));

      h.controller.requestControl();
      h.channel.fromServer('controlGranted', {});
      async.flushMicrotasks();
      expect(h.state.role, RecordRole.master);
      expect(h.state.hostGone, isFalse);
      h.container.dispose();
    });
  });

  test('a phone that leaves the room is not told afterwards', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      _hostLeft(h, async);
      h.controller.leaveRoom();

      async.elapse(const Duration(seconds: 10));
      expect(h.state.hostGone, isFalse);
      h.container.dispose();
    });
  });

  test('the host itself is never told', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      h.channel.fromServer('roomStatus', {
        'roomId': '123',
        'expectedCameraCount': 2,
        'myMemberId': 'host-1',
        'members': [
          {'id': 'host-1', 'cameraIndex': null, 'isMaster': false, 'isReady': true},
        ],
      });
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 10));
      expect(h.state.hostGone, isFalse);
      h.container.dispose();
    });
  });

  test('during a take the notice says the recording goes on', () {
    expect(hostGoneMessage(RecordState()), contains('要繼續錄影'));
    expect(hostGoneMessage(RecordState(status: RecordStatus.recording)), contains('錄影仍在進行'));
  });
}
