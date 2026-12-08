import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';

/// Every notice the record page is shown (it reacts to each change of `error`).
List<String> _notices(RecordHarness h) {
  final notices = <String>[];
  h.container.listen(recordControllerProvider.select((s) => s.error), (_, next) {
    if (next != null) notices.add(next);
  });
  return notices;
}

/// The server closes an idle room: it says so, then hangs up.
void _closeRoom(RecordHarness h, FakeAsync async) {
  h.channel.fromServer('roomClosed', {'reason': 'idle'});
  async.flushMicrotasks();
  h.channel.dropFromServer();
  async.elapse(const Duration(seconds: 30));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the server closes a room nobody recorded in for an hour', () {
    test('a camera leaves the room, is told why and does not rejoin', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        final notices = _notices(h);

        _closeRoom(h, async);

        expect(notices, ['roomClosed']);
        expect(h.state.status, RecordStatus.idle);
        expect(h.state.roomId, isNull);
        expect(h.state.isReconnecting, isFalse);
        expect(h.channels.length, 1);
        h.container.dispose();
      });
    });

    test('a host forgets the room, so the App does not open it again', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        async.flushMicrotasks();
        late SharedPreferences prefs;
        SharedPreferences.getInstance().then((p) => prefs = p);
        async.flushMicrotasks();
        expect(prefs.getString('record_last_host_room'), isNotNull);

        _closeRoom(h, async);

        expect(prefs.getString('record_last_host_room'), isNull);
        expect(h.channels.length, 1);
        h.container.dispose();
      });
    });
  });
}
