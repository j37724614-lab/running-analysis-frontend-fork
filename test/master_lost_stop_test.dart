import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';

Map<String, dynamic> _serverStop({List<int> missing = const []}) => {
  'scheduledStopTime': '2026-12-08T10:00:00.000Z',
  'slowNetworkMode': false,
  'pauseAutoUpload': false,
  'missingCameraIndexes': missing,
  'reason': 'masterLost',
};

void _start(RecordHarness h, FakeAsync async) {
  h.channel.fromServer('startRecording', {
    'scheduledStartTime': '2026-12-08T09:59:00.000Z',
    'recordingSessionId': 's1',
    'runnerId': 'r1',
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

  group('the server stops a take whose host has been gone for 10 minutes', () {
    test('a camera stops and is told why', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _start(h, async);
        final notices = _notices(h);

        h.channel.fromServer('stopRecording', _serverStop());
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.uploading);
        expect(h.state.stoppedRecording?.runSessionId, 's1');
        expect(notices, ['masterLost']);
        h.container.dispose();
      });
    });

    test('a host back while still recording stops and is told why, not which cameras', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        _start(h, async);
        final notices = _notices(h);
        h.channel.dropFromServer();
        async.elapse(const Duration(seconds: 1));

        h.roomStatus(
          myId: 'host-again',
          iAmMaster: true,
          extra: {
            'recordingStatus': 'idle',
            'recording': null,
            'lastStop': _serverStop(missing: [1]),
          },
        );
        async.flushMicrotasks();

        expect(h.state.status, RecordStatus.ready); // a camera is missing: queued
        expect(notices, ['masterLost']);
        h.container.dispose();
      });
    });
  });
}
