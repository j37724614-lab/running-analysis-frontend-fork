import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_record_channel.dart';

/// 跳遠模式 is the room's: every phone learns it from the room status, before the first take,
/// so the pit camera looks for the white take-off board while its anchors are being placed.
void main() {
  test('the host switches the room to long jump', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      h.controller.setLongJump(true);
      async.flushMicrotasks();

      expect(h.state.isLongJump, isTrue);
      expect(h.channel.sentData('setLongJump').single, {'isLongJump': true});
      h.container.dispose();
    });
  });

  test('a room the host opens in long-jump mode is long jump from the start', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.controller.setLongJump(true);
      h.hostRoom(async);

      expect(h.channel.sentData('createRoom').single['isLongJump'], isTrue);
      h.container.dispose();
    });
  });

  test('a camera cannot switch the room', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.controller.setLongJump(true);
      async.flushMicrotasks();

      expect(h.state.isLongJump, isFalse);
      expect(h.channel.sentData('setLongJump'), isEmpty);
      h.container.dispose();
    });
  });

  test('a camera learns the room is long jump before the first take', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      expect(h.state.isLongJump, isFalse);

      h.roomStatus(extra: {'isLongJump': true});
      async.flushMicrotasks();
      expect(h.state.isLongJump, isTrue);

      h.roomStatus(extra: {'isLongJump': false});
      async.flushMicrotasks();
      expect(h.state.isLongJump, isFalse);
      h.container.dispose();
    });
  });

  test('a server that does not say keeps what the phone knows', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.channel.fromServer('startRecording', {'recordingSessionId': 's1', 'isLongJump': true});
      async.flushMicrotasks();
      h.roomStatus(extra: {'recordingStatus': 'idle'});
      async.flushMicrotasks();

      expect(h.state.isLongJump, isTrue);
      h.container.dispose();
    });
  });

  test('the mode of a running take does not change before it stops', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.channel.fromServer('startRecording', {'recordingSessionId': 's1', 'isLongJump': true});
      async.flushMicrotasks();
      h.roomStatus(extra: {'isLongJump': false, 'recordingStatus': 'recording'});
      async.flushMicrotasks();

      expect(h.state.isLongJump, isTrue);
      h.container.dispose();
    });
  });
}
