import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/storage/storage_level.dart';

import 'helpers/fake_record_channel.dart';

const _mb = 1024 * 1024;
const _gb = 1024 * _mb;

Map<String, dynamic> _members({int? camera2Free}) => {
  'members': [
    {'id': 'host-1', 'cameraIndex': null, 'isMaster': true, 'isReady': true},
    {
      'id': 'cam',
      'cameraIndex': 1,
      'isMaster': false,
      'isReady': true,
      'freeStorageBytes': camera2Free,
    },
  ],
};

/// Lets [duration] pass with the server answering every heartbeat, so the connection stays up.
void _elapse(RecordHarness h, FakeAsync async, Duration duration) {
  for (var waited = Duration.zero; waited < duration; waited += const Duration(seconds: 2)) {
    async.elapse(const Duration(seconds: 2));
    h.channel.fromServer('pong', {});
    async.flushMicrotasks();
  }
}

void main() {
  group('how much space is enough', () {
    test('under 2 GB is low and under 500 MB critical', () {
      expect(StorageLevel.of(2 * _gb), StorageLevel.enough);
      expect(StorageLevel.of(2 * _gb - 1), StorageLevel.low);
      expect(StorageLevel.of(500 * _mb), StorageLevel.low);
      expect(StorageLevel.of(500 * _mb - 1), StorageLevel.critical);
    });

    test('is shown in GB, or in MB under 1 GB', () {
      expect(formatStorage(3 * _gb + 300 * _mb), '3.3 GB');
      expect(formatStorage(420 * _mb), '420 MB');
    });
  });

  group('a camera', () {
    test('tells the room how much space it has left once it is in', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 3 * _gb;
        h.joinAsCamera(async);

        expect(h.channel.sentData('updateStorage'), [
          {'freeStorageBytes': 3 * _gb},
        ]);
        expect(h.state.myFreeStorageBytes, 3 * _gb);
        h.container.dispose();
      });
    });

    test('checks every minute and reports a change of 100 MB or a new level', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 2 * _gb + 30 * _mb;
        h.joinAsCamera(async);

        h.freeStorageBytes = 2 * _gb + 10 * _mb;
        _elapse(h, async, const Duration(minutes: 1));
        expect(h.channel.sentData('updateStorage'), hasLength(1));
        expect(h.state.myFreeStorageBytes, 2 * _gb + 10 * _mb);

        h.freeStorageBytes = 2 * _gb - 10 * _mb; // only 20 MB less, but now low
        _elapse(h, async, const Duration(minutes: 1));
        expect(h.channel.sentData('updateStorage').last, {'freeStorageBytes': 2 * _gb - 10 * _mb});

        h.freeStorageBytes = 2 * _gb - 110 * _mb;
        _elapse(h, async, const Duration(minutes: 1));
        expect(h.channel.sentData('updateStorage'), hasLength(3));
        h.container.dispose();
      });
    });

    test('reports again after it rejoined: the room forgot it', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 3 * _gb;
        h.joinAsCamera(async);
        h.channel.dropFromServer();
        async.elapse(const Duration(seconds: 1));
        h.roomStatus(myId: 'cam-again');
        async.flushMicrotasks();

        expect(h.channel.sentData('updateStorage'), [
          {'freeStorageBytes': 3 * _gb},
        ]);
        h.container.dispose();
      });
    });

    test('reports nothing when the space is unknown (the browser cannot tell)', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        async.elapse(const Duration(minutes: 2));
        expect(h.channel.sentData('updateStorage'), isEmpty);
        h.container.dispose();
      });
    });

    test('stops checking once it left the room', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 3 * _gb;
        h.joinAsCamera(async);
        h.controller.leaveRoom();
        h.freeStorageBytes = 100 * _mb;
        async.elapse(const Duration(minutes: 3));
        expect(h.state.myFreeStorageBytes, isNull);
        expect(async.periodicTimerCount, 0);
        h.container.dispose();
      });
    });

    test('stops checking once it gave up rejoining', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 3 * _gb;
        h.joinAsCamera(async);
        h.refuseConnections = true;
        h.channel.dropFromServer();
        async.elapse(const Duration(minutes: 16));
        h.freeStorageBytes = 100 * _mb;
        async.elapse(const Duration(minutes: 3));
        expect(h.state.myFreeStorageBytes, 3 * _gb);
        expect(async.periodicTimerCount, 0);
        h.container.dispose();
      });
    });
  });

  test('a host without a camera does not report its space', () {
    fakeAsync((async) {
      final h = RecordHarness()..freeStorageBytes = 3 * _gb;
      h.controller.createRoom(2);
      async.flushMicrotasks();
      h.channel.fromServer('roomStatus', {
        'roomId': '123',
        'expectedCameraCount': 2,
        ..._members(),
      });
      async.elapse(const Duration(minutes: 2));
      expect(h.channel.sentData('updateStorage'), isEmpty);
      h.container.dispose();
    });
  });

  group('the host', () {
    void status(RecordHarness h, FakeAsync async, {int? camera2Free}) {
      h.channel.fromServer('roomStatus', {
        'roomId': '123',
        'expectedCameraCount': 2,
        'myMemberId': 'host-1',
        ..._members(camera2Free: camera2Free),
      });
      async.flushMicrotasks();
    }

    test('is warned when a camera runs low, again when it gets critical, not on every update', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.createRoom(2);
        async.flushMicrotasks();
        status(h, async, camera2Free: 3 * _gb);
        expect(h.state.storageAlert, isNull);
        expect(h.state.members.last.freeStorageBytes, 3 * _gb);

        status(h, async, camera2Free: 1 * _gb);
        final low = h.state.storageAlert;
        expect((low?.cameraIndex, low?.freeBytes), (1, 1 * _gb));

        status(h, async, camera2Free: 900 * _mb);
        expect(identical(h.state.storageAlert, low), isTrue);

        status(h, async, camera2Free: 400 * _mb);
        expect(h.state.storageAlert?.freeBytes, 400 * _mb);
        h.container.dispose();
      });
    });

    test('is warned again in a new room', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.createRoom(2);
        async.flushMicrotasks();
        status(h, async, camera2Free: 1 * _gb);
        h.controller.leaveRoom();
        h.controller.createRoom(2);
        async.flushMicrotasks();
        status(h, async, camera2Free: 1 * _gb);
        expect(h.state.storageAlert?.cameraIndex, 1);
        h.container.dispose();
      });
    });

    test('only the host is warned about other cameras', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        h.channel.fromServer('roomStatus', {
          'roomId': '123',
          'expectedCameraCount': 2,
          'myMemberId': 'cam-1',
          'members': [
            {'id': 'cam-1', 'cameraIndex': 1, 'isMaster': false, 'isReady': true},
            {'id': 'cam-0', 'cameraIndex': 0, 'isMaster': false, 'freeStorageBytes': 100 * _mb},
          ],
        });
        async.flushMicrotasks();
        expect(h.state.storageAlert, isNull);
        h.container.dispose();
      });
    });

    test('is not warned again when a camera comes back with the same space', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.createRoom(2);
        async.flushMicrotasks();
        status(h, async, camera2Free: 1 * _gb);
        final alert = h.state.storageAlert;
        status(h, async); // the camera rejoined: not reported yet
        status(h, async, camera2Free: 1 * _gb);
        expect(identical(h.state.storageAlert, alert), isTrue);
        h.container.dispose();
      });
    });
  });

  testWidgets('a device row shows the space left, coloured by how short it is', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            FreeStorageLine(freeBytes: 3 * _gb),
            FreeStorageLine(freeBytes: 1 * _gb),
            FreeStorageLine(freeBytes: 300 * _mb),
          ],
        ),
      ),
    );
    Color? colorOf(String text) => tester.widget<Text>(find.text(text)).style?.color;
    expect(colorOf('剩餘空間 3.0 GB'), Colors.grey[700]);
    expect(colorOf('剩餘空間 1.0 GB'), Colors.orange[800]);
    expect(colorOf('剩餘空間 300 MB'), Colors.red);
  });
}
