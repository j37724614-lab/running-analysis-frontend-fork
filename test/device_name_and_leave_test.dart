import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';

const _savedName = {'record_device_name': '左側 i17'};

/// A harness whose saved device name has been read.
RecordHarness _ready(FakeAsync async) {
  final h = RecordHarness();
  async.flushMicrotasks();
  return h;
}

String? _storedName(FakeAsync async) {
  String? name;
  SharedPreferences.getInstance().then((prefs) => name = prefs.getString('record_device_name'));
  async.flushMicrotasks();
  return name;
}

void main() {
  group('a phone carries the name it was given', () {
    test('the saved name goes with joining and with opening a room', () {
      SharedPreferences.setMockInitialValues(_savedName);
      fakeAsync((async) {
        final camera = _ready(async);
        camera.joinAsCamera(async);
        expect(camera.channel.sentData('joinRoom').single['deviceName'], '左側 i17');
        camera.container.dispose();

        final host = _ready(async);
        host.hostRoom(async);
        expect(host.channel.sentData('createRoom').single['deviceName'], '左側 i17');
        host.container.dispose();
      });
    });

    test('the host keeps its name when it turns its own camera on and off', () {
      SharedPreferences.setMockInitialValues(_savedName);
      fakeAsync((async) {
        final h = _ready(async);
        h.hostRoom(async);

        h.controller.toggleMasterRecording(true, 0);
        h.controller.toggleMasterRecording(false);
        async.flushMicrotasks();

        final joins = h.channel.sentData('joinRoom');
        expect(joins.map((join) => join['cameraIndex']), [0, null]);
        expect(joins.map((join) => join['deviceName']), ['左側 i17', '左側 i17']);
        h.container.dispose();
      });
    });

    test('a phone without a name sends an empty one', () {
      SharedPreferences.setMockInitialValues({});
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async); // before or after reading: there is no name to tell
        expect(h.channel.sentData('joinRoom').single['deviceName'], '');
        expect(h.channel.sentData('updateDeviceName'), isEmpty);
        h.container.dispose();
      });
    });

    test('a name read only after joining is sent then', () {
      SharedPreferences.setMockInitialValues(_savedName);
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async); // joins before the saved name was read

        expect(h.channel.sentData('updateDeviceName').single['deviceName'], '左側 i17');
        h.container.dispose();
      });
    });

    test('rejoining after a drop keeps the name', () {
      SharedPreferences.setMockInitialValues(_savedName);
      fakeAsync((async) {
        final h = _ready(async);
        h.joinAsCamera(async);
        h.channel.dropFromServer();
        async.elapse(const Duration(seconds: 1));

        expect(h.channels.length, 2);
        expect(h.channel.sentData('joinRoom').single['deviceName'], '左側 i17');
        h.container.dispose();
      });
    });

    test('renaming is kept on the phone and told to the room', () {
      SharedPreferences.setMockInitialValues({});
      fakeAsync((async) {
        final h = _ready(async);
        h.joinAsCamera(async);

        h.controller.setDeviceName('  右側跳遠坑旁邊的那一台 iPhone  ');
        async.flushMicrotasks();

        const cut = '右側跳遠坑旁邊的那一台 iPhone';
        expect(cut.length, lessThanOrEqualTo(20));
        expect(h.controller.deviceName, cut);
        expect(h.channel.sentData('updateDeviceName').single['deviceName'], cut);
        expect(_storedName(async), cut);

        h.controller.setDeviceName(cut); // unchanged: nothing more to tell
        async.flushMicrotasks();
        expect(h.channel.sentData('updateDeviceName').length, 1);
        h.container.dispose();
      });
    });

    test('a name longer than 20 characters is cut', () {
      SharedPreferences.setMockInitialValues({});
      fakeAsync((async) {
        final h = _ready(async);
        h.controller.setDeviceName('x' * 30);
        async.flushMicrotasks();
        expect(h.controller.deviceName, 'x' * 20);
        h.container.dispose();
      });
    });

    test('renaming outside a room only keeps the name', () {
      SharedPreferences.setMockInitialValues({});
      fakeAsync((async) {
        final h = _ready(async);
        h.controller.setDeviceName('平板');
        async.flushMicrotasks();

        expect(h.channels, isEmpty);
        expect(_storedName(async), '平板');
        h.container.dispose();
      });
    });

    test('the member list reads each name', () {
      final named = RecordMember.fromJson({'id': 'a', 'deviceName': '平板'});
      final older = RecordMember.fromJson({'id': 'b'});
      expect(named.deviceName, '平板');
      expect(older.deviceName, '');
    });
  });

  group('leaving on purpose', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('tells the server before hanging up', () {
      fakeAsync((async) {
        final h = _ready(async);
        h.joinAsCamera(async);

        h.controller.leaveRoom();
        async.flushMicrotasks();

        expect(h.channel.sent.last['type'], 'leaveRoom');
        expect(h.state.roomId, isNull);
        h.container.dispose();
      });
    });

    test('after leaving, the old connection carries nothing more', () {
      fakeAsync((async) {
        final h = _ready(async);
        h.joinAsCamera(async);
        h.controller.leaveRoom();
        async.flushMicrotasks();

        h.controller.leaveRoom();
        h.controller.setDeviceName('平板');
        async.flushMicrotasks();

        expect(h.channel.sentData('leaveRoom').length, 1);
        expect(h.channel.sentData('updateDeviceName'), isEmpty);
        h.container.dispose();
      });
    });

    test('says nothing when not in a room', () {
      fakeAsync((async) {
        final h = _ready(async);
        h.controller.leaveRoom();
        async.flushMicrotasks();
        expect(h.channels, isEmpty);
        h.container.dispose();
      });
    });
  });
}
