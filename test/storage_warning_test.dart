import 'dart:convert';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_notices.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/device_list.dart';
import 'package:frontend/feature/record/storage/storage_level.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:toastification/toastification.dart';

import 'helpers/fake_record_channel.dart';

const _mb = 1024 * 1024;
const _gb = 1024 * _mb;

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
    test('keeps its free space to itself: nothing it sends depends on it', () {
      // what a phone sends in the same minutes with the space it has, apart from times and ids
      List<String> sentWith(int freeBytes) {
        final sent = <String>[];
        fakeAsync((async) {
          final h = RecordHarness()..freeStorageBytes = 3 * _gb;
          h.joinAsCamera(async);
          h.freeStorageBytes = freeBytes;
          _elapse(h, async, const Duration(minutes: 1));
          h.channel.dropFromServer();
          async.elapse(const Duration(seconds: 1));
          h.roomStatus(myId: 'cam-again');
          async.flushMicrotasks();
          expect(h.state.myFreeStorageBytes, freeBytes);
          for (final message in h.channels.expand((channel) => channel.sent)) {
            final data = {...message['data'] as Map<String, dynamic>}
              ..removeWhere((key, _) => key == 'clientSendTime' || key == 'deviceId');
            sent.add(jsonEncode({'type': message['type'], 'data': data}));
          }
          h.container.dispose();
        });
        return sent;
      }

      final withEnough = sentWith(3 * _gb);
      expect(withEnough, isNotEmpty);
      expect(sentWith(100 * _mb), withEnough);
      expect(withEnough.join().toLowerCase(), isNot(contains('storage')));
      expect(withEnough.join(), isNot(contains('${3 * _gb}')));
    });

    test('checks every minute', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 2 * _gb + 30 * _mb;
        h.joinAsCamera(async);
        h.freeStorageBytes = 2 * _gb + 10 * _mb;
        _elapse(h, async, const Duration(minutes: 1));
        expect(h.state.myFreeStorageBytes, 2 * _gb + 10 * _mb);
        h.container.dispose();
      });
    });

    test('knows nothing when the space is unknown (the browser cannot tell)', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        _elapse(h, async, const Duration(minutes: 2));
        expect(h.state.myFreeStorageBytes, isNull);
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
        expect(h.state.myFreeStorageBytes, isNull); // so a new room warns again
        expect(async.periodicTimerCount, 0);
        h.container.dispose();
      });
    });
  });

  group('a host', () {
    test('without a camera does not read its space', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 3 * _gb;
        h.hostRoom(async);
        _elapse(h, async, const Duration(minutes: 2));
        expect(h.state.myFreeStorageBytes, isNull);
        h.container.dispose();
      });
    });

    test('that switches its camera on knows its space at once', () {
      fakeAsync((async) {
        final h = RecordHarness()..freeStorageBytes = 1 * _gb;
        h.hostRoom(async);
        h.controller.toggleMasterRecording(true, 1);
        async.flushMicrotasks();
        expect(h.state.myFreeStorageBytes, 1 * _gb);
        h.container.dispose();
      });
    });
  });

  testWidgets('this phone warns when it gets low and again when critical, not in between', (
    tester,
  ) async {
    final h = RecordHarness();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: ToastificationWrapper(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: RecordNotices(child: SizedBox())),
          ),
        ),
      ),
    );
    h.controller.createRoom(2);
    await tester.pump();
    h.roomStatus(myId: 'host-1', iAmMaster: true);
    await tester.pump();

    // switching the host's camera on reads the space
    Future<int> warningsWith(int freeBytes) async {
      h.freeStorageBytes = freeBytes;
      h.controller.toggleMasterRecording(true, 1);
      var count = 0;
      // long enough for a warning to come and go; the server answers the heartbeats
      for (var second = 0; second < 12; second++) {
        await tester.pump(const Duration(seconds: 1));
        h.channel.fromServer('pong', {});
        count = max(count, find.text('這台手機空間不足').evaluate().length);
      }
      expect(find.text('這台手機空間不足'), findsNothing);
      return count;
    }

    expect(await warningsWith(3 * _gb), 0);
    expect(await warningsWith(1 * _gb), 1);
    expect(await warningsWith(900 * _mb), 0);
    expect(await warningsWith(400 * _mb), 1);
    h.controller.leaveRoom();
    await tester.pumpWidget(const SizedBox());
    h.container.dispose();
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the device list shows the space of this phone only', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: DeviceList(
                state: RecordState(
                  role: RecordRole.master,
                  status: RecordStatus.ready,
                  expectedCameraCount: 2,
                  myMemberId: 'me',
                  myCameraIndex: 0,
                  myFreeStorageBytes: 1 * _gb,
                  members: [
                    RecordMember.fromJson({'id': 'me', 'cameraIndex': 0, 'isMaster': true}),
                    // an older App still reports its space to the room
                    RecordMember.fromJson({
                      'id': 'other',
                      'cameraIndex': 1,
                      'freeStorageBytes': 300 * _mb,
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.widgetWithText(ListTile, '剩餘空間 1.0 GB'), findsOneWidget);
    expect(find.textContaining('剩餘空間'), findsOneWidget);
  });

  testWidgets('the space left is coloured by how short it is', (tester) async {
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
