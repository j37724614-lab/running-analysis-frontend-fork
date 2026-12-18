import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/take_results/take_result.dart';
import 'package:frontend/feature/record/take_results/take_results_card.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

import 'helpers/fake_record_channel.dart';

Map<String, dynamic> _take({
  String session = 's1',
  bool recordOnly = false,
  List<Map<String, dynamic>> cameras = const [],
}) => {
  'recordingSessionId': session,
  'startedAt': '2026-12-18T02:35:12.000Z',
  'runnerName': '王小明',
  'recordOnly': recordOnly,
  'cameras': cameras,
};

void main() {
  group('TakeResult', () {
    test('reads the server\'s take results, newest first', () {
      final takes = TakeResult.listFromJson([
        _take(
          cameras: [
            {'cameraIndex': 0, 'state': 'uploaded', 'sizeBytes': 5, 'serverSizeBytes': 5},
            {'cameraIndex': 1, 'state': 'noVideo', 'reason': 'startFailed'},
            {'cameraIndex': 2, 'state': 'something new'},
          ],
        ),
        _take(session: 's0'),
      ]);
      expect(takes.map((take) => take.recordingSessionId), ['s1', 's0']);
      final cameras = takes.first.cameras;
      expect(cameras.map((c) => c.state), [
        CameraTakeState.uploaded,
        CameraTakeState.noVideo,
        CameraTakeState.unknown,
      ]);
      expect(cameras[1].reason, 'startFailed');
      expect((takes.first.doneCount, takes.first.problemCount), (1, 1));
    });

    test('none from an older server, or for a camera', () {
      expect(TakeResult.listFromJson(null), isEmpty);
    });

    test('a record-only video is done once it is saved on the phone', () {
      const saved = CameraTakeResult(cameraIndex: 0, state: CameraTakeState.saved);
      expect(saved.isDone(recordOnly: true), isTrue);
      expect(saved.isDone(recordOnly: false), isFalse);
    });
  });

  group('in words', () {
    test('each step says where the video is', () {
      String text(CameraTakeResult camera, {bool recordOnly = false}) =>
          cameraTakeText(camera, recordOnly: recordOnly);
      expect(text(const CameraTakeResult(cameraIndex: 0, state: CameraTakeState.recording)), '錄影中');
      expect(
        text(
          const CameraTakeResult(
            cameraIndex: 0,
            state: CameraTakeState.saved,
            savedTo: 'queue',
            sizeBytes: 182000000,
          ),
        ),
        '已存在手機 · 182 MB，等待上傳',
      );
      expect(
        text(
          const CameraTakeResult(
            cameraIndex: 0,
            state: CameraTakeState.uploaded,
            sizeBytes: 182000000,
            serverSizeBytes: 182000000,
          ),
        ),
        '伺服器已收到 · 182 MB',
      );
      expect(
        text(
          const CameraTakeResult(
            cameraIndex: 0,
            state: CameraTakeState.uploaded,
            sizeBytes: 182000000,
            serverSizeBytes: 1000000,
          ),
        ),
        contains('不同'),
      );
      expect(
        text(
          const CameraTakeResult(
            cameraIndex: 0,
            state: CameraTakeState.noVideo,
            reason: 'missedTake',
          ),
        ),
        '沒有影片：那台沒收到開始錄影（網路斷了）',
      );
      expect(
        text(
          const CameraTakeResult(
            cameraIndex: 0,
            state: CameraTakeState.saved,
            savedTo: 'photos',
            sizeBytes: 8400000,
          ),
          recordOnly: true,
        ),
        '已存到這台的相簿 · 8.4 MB',
      );
    });

    test('a take in one line', () {
      final take = TakeResult.fromJson(
        _take(
          cameras: [
            {'cameraIndex': 0, 'state': 'uploaded'},
            {'cameraIndex': 1, 'state': 'uploadFailed'},
          ],
        ),
      );
      expect(takeSummary(take), '1/2 已上傳 · 1 台有問題');
      expect(takeHeading(take), endsWith('王小明'));
    });

    test('sizes as the phones count them', () {
      expect(formatVideoSize(8400000), '8.4 MB');
      expect(formatVideoSize(182400000), '182 MB');
      expect(formatVideoSize(2300000000), '2.3 GB');
    });
  });

  test('the host keeps the take results of its room status', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.hostRoom(async);
      h.roomStatus(
        myId: 'host-1',
        iAmMaster: true,
        extra: {
          'takeResults': [
            _take(
              cameras: [
                {'cameraIndex': 1, 'state': 'saved', 'savedTo': 'queue', 'sizeBytes': 3},
              ],
            ),
          ],
        },
      );
      async.flushMicrotasks();
      expect(h.state.takeResults.single.cameras.single.state, CameraTakeState.saved);
      h.container.dispose();
    });
  });

  test('a camera tells the room once its video is in the upload queue, with its size', () {
    fakeAsync((async) {
      final h = RecordHarness(
        overrides: [
          uploadQueueStoreProvider.overrideWithValue(InMemoryUploadQueueStore()),
          backendProvider.overrideWithValue(FakeBackendRepo()),
        ],
      );
      h.joinAsCamera(async);
      h.controller.queueRecording(
        UploadVideoFile(
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'a.mp4',
          mimeType: 'video/mp4',
        ),
        RecordingSnapshot(
          runSessionId: 's1',
          runnerId: 'runner-1',
          recordedAt: DateTime(2026, 12, 18),
          cameraIndex: 1,
          cameraCount: 2,
          fps: 60,
          note: '',
          isLongJump: true,
          runningDirection: 'auto',
        ),
      );
      async.flushMicrotasks();
      expect(h.channel.sentData('videoSaved').first, {
        'recordingSessionId': 's1',
        'savedTo': 'queue',
        'sizeBytes': 3,
      });
      h.container.dispose();
    });
  });

  testWidgets('the card shows every camera of the latest take and the takes before', (
    tester,
  ) async {
    final h = RecordHarness();
    h.controller.createRoom(2);
    await tester.pump();
    h.roomStatus(
      myId: 'host-1',
      iAmMaster: true,
      extra: {
        'takeResults': [
          _take(
            cameras: [
              {'cameraIndex': 0, 'state': 'uploaded', 'serverSizeBytes': 182000000},
              {'cameraIndex': 1, 'state': 'noVideo', 'reason': 'startFailed'},
            ],
          ),
          _take(
            session: 's0',
            cameras: [
              {'cameraIndex': 0, 'state': 'uploaded'},
              {'cameraIndex': 1, 'state': 'uploaded'},
            ],
          ),
        ],
      },
    );
    await tester.pump();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) =>
                  TakeResultsCard(state: ref.watch(recordControllerProvider)),
            ),
          ),
        ),
      ),
    );

    expect(find.text('各台影片'), findsOneWidget);
    expect(find.textContaining('伺服器已收到 · 182 MB'), findsOneWidget);
    expect(find.textContaining('沒有影片：開始錄影失敗'), findsOneWidget);
    expect(find.textContaining('2/2 已上傳'), findsOneWidget);
    h.container.dispose();
  });
}
