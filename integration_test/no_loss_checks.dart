// No take lost: with several cameras recording in sync, every camera's video of every take ends up
// either on the server or kept on that phone (its upload queue, Documents/upload_queue), never
// nowhere; and once the network is back, all of it reaches the server.
//
// A host and two cameras in a real room (real server, rooms in memory only). Each camera is the
// App's own RecordController with its own upload queue on disk (a folder per camera), and does after
// each stop what the camera view does (record_camera_view.dart: _stopAndQueue in slow-network mode,
// _processUpload otherwise). The upload API is a stand-in server ([FlakyUploadServer]) that can
// refuse uploads: nothing reaches the real server's database. The videos are made-up files of a
// few MB; the real camera is covered by the other checks.
//
// Along the way: some uploads fail, camera 2 drops its room connection, and camera 2 is closed
// and opened again (the App killed and restarted) with videos still waiting. At the end the network
// is healthy and "全部上傳" is pressed on each camera.
//
// Not covered: real phones (each with its own App), the real upload API (it creates run sessions
// in the database), and the room being told about a failed upload (that goes through a sync
// report, which the server keeps).
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/entities/upload_seperately_status.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store_io.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';

import 'room_checks.dart';

/// The server's upload API (rest_backend_repo.dart: uploadVideo, then uploadSeperatelyNew), kept
/// in memory. With [failEvery] n, every n-th upload is refused.
class FlakyUploadServer implements BackendInterface {
  FlakyUploadServer({this.failEvery = 0, this.delay = const Duration(milliseconds: 300)});

  int failEvery;
  final Duration delay;
  int attempts = 0;
  int refused = 0;

  /// Take (run session id) → camera index → bytes received.
  final received = <String, Map<int, int>>{};

  /// A camera's video of a take that arrived more than once.
  final duplicates = <String>[];

  final _temp = <String, int>{};

  @override
  Future<String> uploadVideo(int index, UploadVideoFile file) async {
    final attempt = ++attempts;
    await Future<void>.delayed(delay);
    if (failEvery > 0 && attempt % failEvery == 0) {
      refused++;
      throw Exception('模擬上傳失敗（第 $attempt 次）');
    }
    final size = file.path != null ? File(file.path!).lengthSync() : file.bytes!.length;
    expect(size, file.length, reason: '上傳送出的大小跟佇列記的不一樣');
    final id = 'temp$attempt';
    _temp[id] = size;
    return id;
  }

  @override
  Future<UploadSeperatelyStatus> uploadSeperatelyNew(
    String runnerId,
    DateTime date,
    int cameraCount,
    int fps,
    String note,
    bool isLongJump,
    int cameraIndex,
    String tempVideoId,
    AnchorResult? anchors, {
    String? runSessionId,
    String runningDirection = RunningDirection.auto,
  }) async {
    expect(runSessionId, isNotNull, reason: '上傳沒有帶這一趟的 id：兩台的影片湊不成同一趟');
    final take = received.putIfAbsent(runSessionId!, () => {});
    if (take.containsKey(cameraIndex)) duplicates.add('$runSessionId 相機 ${cameraIndex + 1}');
    take[cameraIndex] = _temp.remove(tempVideoId)!;
    final missing = [
      for (var i = 0; i < cameraCount; i++)
        if (!take.containsKey(i)) i,
    ];
    return UploadSeperatelyStatus(
      runnerId: runnerId,
      runSessionId: runSessionId,
      isAllUploaded: missing.isEmpty,
      unuploadedCameraIndexes: missing,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// One camera's video of one take.
typedef _Video = ({String take, int camera, int size});

/// Records [takes] synced takes with a host and two cameras and checks that no video is lost.
/// [slowNetwork]: the room's 網路慢模式 (videos queue and upload in the background) or not (each
/// camera uploads right after the stop and the room waits). [folder] holds the cameras' queues.
Future<void> noTakeLost({
  required Directory folder,
  bool slowNetwork = true,
  int takes = 6,
  Future<int?> Function()? readFreeStorage,
}) async {
  final server = FlakyUploadServer(failEvery: 3);
  final random = Random(7);
  final expected = <_Video>[];
  final stores = <int, FileUploadQueueStore>{
    for (final camera in [0, 1])
      camera: FileUploadQueueStore(() async {
        final dir = Directory('${folder.path}/camera${camera + 1}');
        return dir.create(recursive: true);
      }),
  };
  // nothing left from an earlier run
  for (final store in stores.values) {
    for (final item in await store.loadAll()) {
      await store.delete(item.id);
    }
  }

  await withPhones((open) async {
    TestPhone openCamera(int camera) {
      final phone = TestPhone.open(
        '相機 ${camera + 1}',
        readFreeStorage: readFreeStorage,
        backend: server,
        queueStore: stores[camera],
      );
      return phone;
    }

    final host = open('房主');
    final roomId = await openRoom(host, cameras: 2);
    final cameras = [openCamera(0), openCamera(1)];
    try {
      for (final (index, camera) in cameras.indexed) {
        await joinRoom(host, camera, roomId, index);
      }
      host.controller.setRunner('stress-runner', '壓力測試');
      host.controller.setSlowNetworkMode(slowNetworkMode: slowNetwork, pauseAutoUpload: false);
      for (final camera in cameras) {
        await camera.until((s) => s.slowNetworkMode == slowNetwork, '沒收到房主的網路慢模式設定');
      }

      for (var take = 1; take <= takes; take++) {
        // take 3: camera 2's room connection drops right after the stop, while it saves and uploads
        await _recordOneTake(
          host,
          cameras,
          take: take,
          slowNetwork: slowNetwork,
          dropCamera2: take == 3,
          random: random,
          folder: folder,
          expected: expected,
        );
        await _settled(cameras);
        await _expectNothingLost(server, stores, expected, '第 $take 趟後');
      }
      log(
        '多相機${slowNetwork ? '（網路慢模式）' : ''}：$takes 趟、${expected.length} 支影片；'
        '上傳 ${server.attempts} 次、模擬失敗 ${server.refused} 次；'
        '還留在手機：相機 1 ${(await stores[0]!.loadAll()).length} 支、相機 2 ${(await stores[1]!.loadAll()).length} 支',
      );

      // the App is closed and opened again on camera 2: its waiting videos are read back from disk
      cameras[1].close();
      cameras[1] = openCamera(1);
      final waiting = (await stores[1]!.loadAll()).length;
      await cameras[1].until((s) => s.uploadQueue.length >= waiting, '重開 App 後佇列沒讀回 $waiting 支影片');

      // the network is back: 「全部上傳」 on each camera, and everything must reach the server
      server.failEvery = 0;
      for (final camera in cameras) {
        camera.controller.uploadAllQueued();
      }
      await _settled(cameras, everythingUploaded: true);
      await _expectNothingLost(server, stores, expected, '全部上傳後', allOnServer: true);
      if (server.duplicates.isNotEmpty) {
        log('同一支影片傳了兩次（不算遺失，但伺服器會收到重複）：${server.duplicates.join('、')}');
      }
    } finally {
      for (final camera in cameras) {
        camera.close();
      }
      for (final store in stores.values) {
        for (final item in await store.loadAll()) {
          await store.delete(item.id);
        }
      }
    }
  }, readFreeStorage: readFreeStorage);
}

Future<void> _recordOneTake(
  TestPhone host,
  List<TestPhone> cameras, {
  required int take,
  required bool slowNetwork,
  required bool dropCamera2,
  required Random random,
  required Directory folder,
  required List<_Video> expected,
}) async {
  await host.until((s) => s.status == RecordStatus.ready, '房主還不能錄第 $take 趟');
  for (final camera in cameras) {
    // a camera still rejoining after a drop would sit the take out (and rightly have no video)
    await camera.until(
      (s) => s.status == RecordStatus.ready && !s.isReconnecting && s.roomId != null,
      '還不能錄第 $take 趟（還在重新連線？）',
      timeout: const Duration(seconds: 30),
    );
  }
  final queuedBefore = [for (final camera in cameras) camera.state.queuedStopCount];
  host.controller.startRecording();
  for (final phone in [host, ...cameras]) {
    await phone.until((s) => s.status == RecordStatus.recording, '第 $take 趟沒收到開始錄影');
  }
  await Future<void>.delayed(const Duration(seconds: 1));
  host.controller.stopRecording();
  for (final phone in [host, ...cameras]) {
    await phone.until((s) => s.status != RecordStatus.recording, '第 $take 趟沒收到停止錄影');
  }

  final failed = <int>[];
  await Future.wait([
    for (final (index, camera) in cameras.indexed)
      () async {
        final snapshot = camera.state.stoppedRecording;
        expect(snapshot, isNotNull, reason: '相機 ${index + 1} 第 $take 趟停止後沒有這一趟的資料');
        expect(
          snapshot!.runSessionId,
          host.state.recordingSessionId,
          reason: '相機 ${index + 1} 第 $take 趟記的是別一趟的 id：影片會掛到錯的一趟',
        );
        if (slowNetwork) {
          expect(
            camera.state.queuedStopCount,
            queuedBefore[index] + 1,
            reason: '網路慢模式下相機 ${index + 1} 第 $take 趟沒有排進佇列',
          );
        }
        // the video the camera just wrote (a few MB of made-up bytes)
        final size = (1 + random.nextInt(3)) * 1024 * 1024 + random.nextInt(1024);
        final file = File('${folder.path}/take${take}_cam${index + 1}.mp4');
        await file.writeAsBytes(List<int>.generate(size, (i) => i & 0xff), flush: true);
        expected.add((take: snapshot.runSessionId!, camera: index, size: size));
        if (dropCamera2 && index == 1) await camera.lastChannel?.sink.close();
        final video = UploadVideoFile.onDisk(
          path: file.path,
          length: size,
          filename: 'take$take.mp4',
          mimeType: 'video/mp4',
        );
        if (slowNetwork) {
          await camera.controller.queueRecording(video, snapshot);
        } else {
          final uploaded = await camera.controller.queueRecording(video, snapshot, uploadNow: true);
          if (!uploaded) {
            failed.add(index);
            // what the camera view does, without the failure report (the server keeps those)
            camera.controller.reportRecordingFailure('上傳失敗，影片已保留在待上傳佇列');
          }
        }
      }(),
  ]);
  if (!slowNetwork && failed.isNotEmpty) {
    // in the App the server tells the room a camera failed (cameraFailed); here nobody can, so
    // the phones stop waiting for this take as they would then
    for (final phone in [host, ...cameras]) {
      phone.controller.stopWaitingForUploads();
    }
  }
}

/// Waits until no camera is uploading or has a video waiting its turn (failed ones stay).
Future<void> _settled(List<TestPhone> cameras, {bool everythingUploaded = false}) async {
  for (final camera in cameras) {
    await camera.until(
      (s) => s.uploadQueue.every(
        (item) =>
            item.status == PendingUploadStatus.completed ||
            (!everythingUploaded && item.status == PendingUploadStatus.failed),
      ),
      everythingUploaded ? '網路恢復、按了全部上傳後，還有影片沒傳上去' : '上傳一直沒結束',
      timeout: const Duration(seconds: 60),
    );
  }
}

/// Every video recorded so far is on the server or on its camera's disk (with its full size).
Future<void> _expectNothingLost(
  FlakyUploadServer server,
  Map<int, FileUploadQueueStore> stores,
  List<_Video> expected,
  String when, {
  bool allOnServer = false,
}) async {
  final onPhone = {
    for (final MapEntry(key: camera, value: store) in stores.entries) camera: await store.loadAll(),
  };
  for (final video in expected) {
    final label = '相機 ${video.camera + 1} 的這一趟（${video.take}）';
    final atServer = server.received[video.take]?[video.camera];
    if (atServer != null) {
      expect(atServer, video.size, reason: '$when：$label 傳到伺服器的大小不對');
      continue;
    }
    expect(allOnServer, isFalse, reason: '$when：$label 沒傳上伺服器');
    final kept = onPhone[video.camera]!.where(
      (item) =>
          item.snapshot.runSessionId == video.take && item.snapshot.cameraIndex == video.camera,
    );
    expect(kept, isNotEmpty, reason: '$when：$label 不在伺服器、也不在手機上：遺失了');
    expect(File(kept.first.path!).lengthSync(), video.size, reason: '$when：$label 留在手機上的檔案不完整');
  }
  if (allOnServer) {
    for (final MapEntry(key: camera, value: items) in onPhone.entries) {
      expect(items, isEmpty, reason: '$when：相機 ${camera + 1} 傳完了手機上還留著 ${items.length} 支');
    }
  }
}
