// Load test for the native iOS App: what only shows after half an hour of recording. The quick
// checks are in iphone_device_test.dart; run those first.
//
//   flutter drive --profile --driver=test_driver/integration_test.dart \
//     --target=integration_test/iphone_stress_test.dart -d <iPhone id>
//
// The field use: a session of many short takes (10-20 s each) for half an hour or more.
//
// 1. Recording session (runs by default): a room with a host and two cameras kept open, a take of
//    STRESS_TAKE_SECONDS (default 15) started every STRESS_TAKE_SECONDS + STRESS_GAP_SECONDS
//    (default 20) for STRESS_MINUTES (default 30, about 50 takes), camera 1 recording with the real
//    camera. Every take must start and stop on time (the same 50 ms as the quick checks), no phone
//    may drop out of the room, the App's memory must not keep growing take after take, and the
//    deleted takes must give their space back. Heat, battery, memory and space are read after
//    every take. Talks to the real server (rooms in memory only; nothing uploaded, nothing in its
//    database).
// 2. One take recorded without stopping for STRESS_MINUTES (STRESS_TEST=long or all): not the
//    field use, but the hardest case for heat. The take must not stop by itself, iOS must not shut
//    the camera off for heat, the video must be as long as the time recorded, and the file must
//    stream for upload without the App's memory growing with it. It also prints how many minutes
//    fit the server's 2 GB upload limit.
//
// Options (--dart-define=NAME=value):
//   STRESS_MINUTES=30        how long each run lasts
//   STRESS_TEST=session      session | long | all
//   STRESS_TAKE_SECONDS=15   STRESS_GAP_SECONDS=20   (the session's rhythm)
//   STRESS_PHOTOS=true       also save every take to Photos, as with the record page's Photos
//                            switch on (about 50 clips; delete them afterwards)
//   STRESS_QUEUE=false       delete each take instead of keeping it in the upload queue. By
//                            default every take goes into the App's upload queue
//                            (Documents/upload_queue) and stays there, as when the network is too
//                            slow to keep up: at the end the whole queue must read back, then the
//                            test removes its takes from it.
//
// Before running: phone charged or on its charger as it will be in the field, unlocked, held
// landscape on a stand, back camera uncovered, Low Power Mode off, at least
// (STRESS_MINUTES × 0.2 GB) + 2 GB free. To see how heat behaves, run it where the phone will
// stand (in the sun, in its case).
//
// Each reading is printed with the prefix [iPhone 測試]; after the run:
//   grep "\[iPhone 測試\]" ~/drive_log.txt
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:dio/dio.dart' show MultipartFile;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/camera_lifecycle.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store_io.dart';
import 'package:path_provider/path_provider.dart';

import 'on_phone.dart';
import 'room_checks.dart';

const _minutes = int.fromEnvironment('STRESS_MINUTES', defaultValue: 30);
const _which = String.fromEnvironment('STRESS_TEST', defaultValue: 'session');
const _takeSeconds = int.fromEnvironment('STRESS_TAKE_SECONDS', defaultValue: 15);
const _gapSeconds = int.fromEnvironment('STRESS_GAP_SECONDS', defaultValue: 20);
const _savePhotos = bool.fromEnvironment('STRESS_PHOTOS');
const _queueTakes = bool.fromEnvironment('STRESS_QUEUE', defaultValue: true);

/// Ids of the takes this test puts in the upload queue: removed at the end, and at the start in
/// case an earlier run was cut off (the App would otherwise try to upload them).
const _queueIdPrefix = 'stress_';

const _sampleEvery = Duration(seconds: 30);
const _mb = 1024 * 1024;

/// The App's memory may grow this much over a run before it counts as a leak.
const _maxMemoryGrowth = 200 * _mb;

/// iOS closes an App that runs out of memory: stop before that, with the reason.
const _minMemoryLeft = 150 * _mb;

/// Below this the take cannot finish (the record room warns at 2 GB).
const _minFreeSpace = 1024 * _mb;

/// The biggest upload the server takes (nginx, client_max_body_size 2G).
const _serverUploadLimit = 2048 * _mb;

final _runTimeout = Timeout(Duration(minutes: _minutes + 15));

void _log(String message) {
  // ignore: avoid_print
  print('[iPhone 測試] $message');
}

String _mmss(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// The worst and the first/last readings of a run.
class _Readings {
  DeviceHealth? first;
  DeviceHealth? last;
  String hottest = 'nominal';
  String hottestCamera = 'nominal';
  int? leastMemoryLeft;
  int mostMemoryUsed = 0;

  /// Reads the phone, shows it on the progress screen, and fails when it can go on no longer.
  Future<DeviceHealth> take(String when) async {
    final health = await DeviceHealth.read();
    first ??= health;
    last = health;
    if (DeviceHealth.rank(health.thermal) > DeviceHealth.rank(hottest)) hottest = health.thermal;
    if (DeviceHealth.rank(health.cameraPressure) > DeviceHealth.rank(hottestCamera)) {
      hottestCamera = health.cameraPressure;
    }
    final left = health.memoryLeftBytes;
    if (left != null && (leastMemoryLeft == null || left < leastMemoryLeft!)) {
      leastMemoryLeft = left;
    }
    if (health.rssBytes > mostMemoryUsed) mostMemoryUsed = health.rssBytes;
    progress.noteCurrent('$when：${health.describe()}');

    expect(
      health.cameraPressure,
      isNot('shutdown'),
      reason: '$when：手機太熱，iOS 把相機關掉了（相機熱度 shutdown）',
    );
    if (left != null) {
      expect(
        left,
        greaterThan(_minMemoryLeft),
        reason: '$when：App 只剩 ${left ~/ _mb} MB 記憶體可用，iOS 快要把它關掉',
      );
    }
    final free = health.freeBytes;
    if (free != null) {
      expect(free, greaterThan(_minFreeSpace), reason: '$when：手機只剩 ${free ~/ _mb} MB，錄不下去了');
    }
    return health;
  }

  String summary() {
    final a = first!, b = last!;
    final battery = a.batteryPercent == null || b.batteryPercent == null
        ? '?'
        : '${a.batteryPercent}% → ${b.batteryPercent}%';
    return '最熱：$hottest（相機 $hottestCamera）；電量 $battery'
        '${b.charging ? '（有充電）' : ''}；App 記憶體 ${a.rssBytes ~/ _mb} → ${b.rssBytes ~/ _mb} MB'
        '（最多 ${mostMemoryUsed ~/ _mb} MB，最少還能用 ${(leastMemoryLeft ?? 0) ~/ _mb} MB）';
  }

  /// Heat iOS acts on: from critical it may shut the camera off mid-take.
  void expectNotCritical() {
    expect(
      DeviceHealth.rank(hottest),
      lessThan(DeviceHealth.rank('critical')),
      reason: '手機溫度到了 $hottest：iOS 隨時可能關掉相機',
    );
  }
}

/// The main camera, opened once for the whole session and locked landscape for each take, as the
/// record page keeps it open between takes.
class _SessionCamera implements SyncedCamera {
  CameraController? _controller;
  int videoBytes = 0;

  /// What the takes saved to Photos so far take up (STRESS_PHOTOS): space that is meant to go.
  int photosBytes = 0;

  /// The takes kept in the upload queue (STRESS_QUEUE), by id, with their size.
  final queued = <String, int>{};
  final _queue = FileUploadQueueStore(getApplicationDocumentsDirectory);

  int get queuedBytes => queued.values.fold(0, (sum, size) => sum + size);

  /// Takes the camera could not record, each with what iOS said around it. The round goes on after
  /// one, as the field would, and fails at the end: a run tells how often it happens.
  final failures = <String>[];

  /// What the camera plugin reported during the current take (its errorDescription).
  final _cameraErrors = <String>[];
  String? _lastCameraError;
  int _take = 0;
  DateTime _takeStart = DateTime.now();
  bool _recording = false;

  @override
  Future<void> prepare() async {
    _take++;
    _takeStart = DateTime.now();
    _cameraErrors.clear();
    var controller = _controller;
    if (controller == null) {
      final (:back, :lenses) = await backCameras();
      final opened = controller = _controller = await openAsRecordPage(back[lenses.main]);
      _lastCameraError = null;
      opened.addListener(() => _noteCameraError(opened));
    }
    final orientation =
        landscapeCaptureOrientation(controller.value.deviceOrientation) ??
        DeviceOrientation.landscapeRight;
    await controller.lockCaptureOrientation(orientation);
    await controller.prepareForVideoRecording();
  }

  void _noteCameraError(CameraController camera) {
    final error = camera.value.errorDescription;
    if (error == null || error == _lastCameraError) return;
    _lastCameraError = error;
    if (_cameraErrors.length < 5) _cameraErrors.add('${DeviceHealth.clock(DateTime.now())} $error');
  }

  @override
  Future<int?> start() async {
    final watch = Stopwatch()..start();
    try {
      await _controller!.startVideoRecording().timeout(const Duration(seconds: 15));
    } catch (error) {
      await _failed('開始錄影', error);
      return null;
    }
    _recording = true;
    return watch.elapsedMilliseconds;
  }

  /// Notes a take the camera could not record, with what iOS and the camera plugin said since a
  /// little before it began, and opens the camera afresh for the next take, as the record page does
  /// (record_camera_view.dart, _replaceCameraAfterFailedStop): after a failed stop the plugin still
  /// counts the camera as recording and would refuse every later take.
  Future<void> _failed(String step, Object error) async {
    final health = await DeviceHealth.read();
    final events = health.eventsSince(_takeStart.subtract(const Duration(seconds: 10)));
    final text =
        '第 $_take 趟$step失敗（${DeviceHealth.clock(DateTime.now())}）：$error｜'
        '相機回報：${_cameraErrors.isEmpty ? '（沒有）' : _cameraErrors.join('；')}｜'
        'iOS 事件：${events.isEmpty ? '（沒有）' : events.join('；')}｜'
        '當時：${health.describe()}';
    failures.add(text);
    _log(text);
    final camera = _controller;
    _controller = null;
    await camera?.dispose();
  }

  @override
  Future<Duration?> stop() async {
    if (!_recording) return null;
    _recording = false;
    final XFile take;
    try {
      take = await _controller!.stopVideoRecording().timeout(const Duration(seconds: 30));
    } catch (error) {
      await _failed('停止錄影', error);
      return null;
    }
    final file = File(take.path);
    try {
      videoBytes = file.lengthSync();
      if (_savePhotos) {
        final result = await photosBackup.save(take.path);
        expect(result, PhotosBackupResult.inPhotos, reason: '這一趟存不進相簿（$result）');
        photosBytes += videoBytes;
      }
      final length = await videoDuration(take.path);
      if (_queueTakes) {
        // as the record page does after a take: the file moves into Documents/upload_queue
        final id = '$_queueIdPrefix${queued.length + 1}_${DateTime.now().millisecondsSinceEpoch}';
        final stored = await _queue.save(
          PendingVideoUpload(
            id: id,
            snapshot: RecordingSnapshot(
              runSessionId: 'stress',
              runnerId: 'stress',
              recordedAt: DateTime.now(),
              cameraIndex: 0,
              cameraCount: 2,
              fps: recordFps,
              note: 'stress test',
              isLongJump: true,
            ),
            path: take.path,
            sizeInBytes: videoBytes,
            filename: '$id.mp4',
            mimeType: 'video/mp4',
          ),
        );
        queued[id] = videoBytes;
        expect(File(stored.path!).lengthSync(), videoBytes, reason: '搬進待上傳佇列後檔案大小變了');
      }
      return length;
    } finally {
      if (file.existsSync()) await file.delete();
    }
  }

  /// Removes this test's takes from the upload queue, including any an earlier run left behind.
  Future<void> clearQueue() async {
    final leftovers = (await _queue.loadAll())
        .where((item) => item.id.startsWith(_queueIdPrefix))
        .map((item) => item.id);
    for (final id in {...queued.keys, ...leftovers}) {
      await _queue.delete(id);
    }
    queued.clear();
  }

  Future<void> dispose() async => _controller?.dispose();
}

/// Videos a failed stop left in the camera plugin's folder (Documents/camera/videos): no one moves
/// or deletes them, so they would fill the phone. Reports and removes the ones from this run.
Future<void> _reportOrphanVideos({required DateTime since}) async {
  final folder = Directory('${(await getApplicationDocumentsDirectory()).path}/camera/videos');
  if (!folder.existsSync()) return;
  final orphans = [
    for (final file in folder.listSync().whereType<File>())
      if (!file.statSync().modified.isBefore(since)) file,
  ];
  if (orphans.isEmpty) return;
  final bytes = orphans.fold(0, (sum, file) => sum + file.lengthSync());
  _log('相機資料夾留下 ${orphans.length} 支沒用的影片（${bytes ~/ _mb} MB）：失敗的那幾趟，App 不會清掉');
  for (final file in orphans) {
    await file.delete();
  }
}

void main() {
  startOnPhone();
  progress.timeLimitHint = '這一輪約 $_minutes 分鐘';
  final runLong = _which == 'all' || _which == 'long';
  final runSession = _which == 'all' || _which == 'session';

  section('負重測試（每一輪 $_minutes 分鐘）', () {
    check(
      '一趟連續錄 $_minutes 分鐘：不會自己停、不會過熱關相機、長度對',
      (tester) async {
        final readings = _Readings();
        final (:back, :lenses) = await backCameras();
        final camera = await openAsRecordPage(back[lenses.main]);
        await keepScreenOn(true);
        File? video;
        try {
          final orientation =
              landscapeCaptureOrientation(camera.value.deviceOrientation) ??
              DeviceOrientation.landscapeRight;
          await camera.lockCaptureOrientation(orientation);
          await camera.prepareForVideoRecording();
          await readings.take('開錄前');
          await camera.startVideoRecording().timeout(const Duration(seconds: 15));
          final watch = Stopwatch()..start();
          final total = const Duration(minutes: _minutes);
          while (watch.elapsed < total) {
            final left = total - watch.elapsed;
            await Future<void>.delayed(left < _sampleEvery ? left : _sampleEvery);
            final when = '錄了 ${_mmss(watch.elapsed)}';
            expect(camera.value.isRecordingVideo, isTrue, reason: '$when：相機自己停止錄影了');
            expect(
              camera.value.hasError,
              isFalse,
              reason: '$when：相機出錯：${camera.value.errorDescription}',
            );
            await readings.take(when);
          }
          final recorded = watch.elapsed;
          final stopWatch = Stopwatch()..start();
          final take = await camera.stopVideoRecording().timeout(const Duration(minutes: 3));
          video = File(take.path);
          final stopMs = stopWatch.elapsedMilliseconds;
          final size = video.lengthSync();
          final length = await videoDuration(take.path);
          final mbPerMinute = size / _mb / (recorded.inSeconds / 60);
          _log(
            '連續錄 ${_mmss(recorded)}：影片 ${_mmss(length)}、${(size / _mb).round()} MB'
            '（每分鐘 ${mbPerMinute.toStringAsFixed(0)} MB），停止花了 $stopMs ms',
          );
          // nginx in front of the server takes at most 2 GB per upload (long_jump_analysis.conf,
          // client_max_body_size 2G): a bigger take is refused
          final minutesPer2Gb = (_serverUploadLimit / _mb / mbPerMinute).floor();
          _log('照這個大小，一趟最多錄 $minutesPer2Gb 分鐘還傳得上去（伺服器一次只收 2 GB）');
          // the whole time recorded, within 0.5 % (at least 3 s): a camera that paused would be short
          final slackMs = (recorded.inMilliseconds * 0.005).round().clamp(3000, 60000);
          expect(
            length.inMilliseconds,
            inInclusiveRange(recorded.inMilliseconds - slackMs, recorded.inMilliseconds + slackMs),
            reason: '錄了 ${_mmss(recorded)}，影片卻是 ${_mmss(length)}：中間有一段沒錄到',
          );

          // the upload streams the file (rest_backend_repo.dart): read it the same way and watch
          // that the App's memory does not grow with it
          final before = ProcessInfo.currentRss;
          var sent = 0;
          var peak = before;
          final part = await MultipartFile.fromFile(take.path, filename: 'stress.mp4');
          await for (final chunk in part.finalize()) {
            sent += chunk.length;
            final rss = ProcessInfo.currentRss;
            if (rss > peak) peak = rss;
          }
          _log('照上傳的方式讀完整支影片：App 記憶體 ${before ~/ _mb} → 最多 ${peak ~/ _mb} MB');
          expect(sent, size, reason: '上傳會送出 $sent bytes，檔案卻有 $size bytes');
          expect(
            peak - before,
            lessThan(_maxMemoryGrowth),
            reason: '讀這支影片時 App 多用了 ${(peak - before) ~/ _mb} MB：上傳會把它整支讀進記憶體',
          );

          if (_savePhotos) {
            final saveWatch = Stopwatch()..start();
            final result = await photosBackup.save(take.path);
            _log('存到相簿：$result，花了 ${saveWatch.elapsed.inSeconds} 秒');
            expect(result, PhotosBackupResult.inPhotos, reason: '這支長影片存不進相簿');
          }

          await readings.take('結束');
          _log('連續錄影：${readings.summary()}');
          readings.expectNotCritical();
        } finally {
          await camera.dispose();
          await keepScreenOn(false);
          if (video != null && video.existsSync()) await video.delete();
        }
      },
      timeout: _runTimeout,
      skip: !runLong,
    );

    check(
      '$_minutes 分鐘的錄影場次：每 ${_takeSeconds + _gapSeconds} 秒一趟、每趟 $_takeSeconds 秒，兩台相機同步',
      (tester) async {
        final readings = _Readings();
        final camera = _SessionCamera();
        await keepScreenOn(true);
        final startLate = <int>[], stopLate = <int>[], startCall = <int>[], rtts = <int>[];
        int? memoryAfterFirst, freeAfterFirst, photosAfterFirst, queuedAfterFirst;
        final sessionStart = DateTime.now();
        try {
          await camera.clearQueue();
          await readings.take('開房前');
          final takes = await recordingSession(
            cameraA: camera,
            total: const Duration(minutes: _minutes),
            takeSeconds: _takeSeconds,
            gapSeconds: _gapSeconds,
            afterTake: (number, take, rttMs) async {
              startLate.addAll(take.startLateMs);
              stopLate.addAll(take.stopLateMs);
              if (take.startCallMs != null) startCall.add(take.startCallMs!);
              if (rttMs != null) rtts.add(rttMs);
              _log(
                '第 $number 趟：開始晚 ${take.startLateMs.join('/')} ms、停止晚 '
                '${take.stopLateMs.join('/')} ms、'
                '${take.length == null ? '相機 1 沒錄成' : '開錄花 ${take.startCallMs} ms、影片 '
                          '${take.length!.inMilliseconds} ms（${camera.videoBytes ~/ _mb} MB）'}'
                '；來回 $rttMs ms',
              );
              final health = await readings.take('第 $number 趟後');
              // the first take's memory and space are the baseline: what a session adds after
              // that must not keep growing
              memoryAfterFirst ??= health.rssBytes;
              freeAfterFirst ??= health.freeBytes;
              photosAfterFirst ??= camera.photosBytes;
              queuedAfterFirst ??= camera.queuedBytes;
              final grown = health.rssBytes - memoryAfterFirst!;
              expect(
                grown,
                lessThan(_maxMemoryGrowth),
                reason: '第 $number 趟後 App 比第 1 趟後多用了 ${grown ~/ _mb} MB：每趟都留下東西沒放掉',
              );
              final free = health.freeBytes;
              if (free != null && freeAfterFirst != null) {
                // the copies in Photos and the takes waiting in the queue are meant to stay: only
                // what is gone beyond them counts
                final kept =
                    (camera.photosBytes - photosAfterFirst!) +
                    (camera.queuedBytes - queuedAfterFirst!);
                final lost = freeAfterFirst! - free - kept;
                expect(
                  lost,
                  lessThan(500 * _mb),
                  reason: '第 $number 趟後手機少了 ${lost ~/ _mb} MB：刪掉的影片沒把空間還回來',
                );
              }
            },
          );
          int worst(List<int> values) =>
              values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
          int average(List<int> values) =>
              values.isEmpty ? 0 : values.reduce((a, b) => a + b) ~/ values.length;
          _log(
            '錄影場次：$takes 趟；開始最多晚 ${worst(startLate)} ms、停止最多晚 ${worst(stopLate)} ms；'
            '開錄平均花 ${average(startCall)} ms（最久 ${worst(startCall)} ms）；'
            '來回平均 ${average(rtts)} ms（最久 ${worst(rtts)} ms）',
          );
          _log('錄影場次：${readings.summary()}');
          _log(
            '錄影場次：$takes 趟裡相機 1 失敗 ${camera.failures.length} 趟'
            '${camera.failures.isEmpty ? '' : '（每一趟的原因在上面「第 N 趟…失敗」）'}',
          );
          await _reportOrphanVideos(since: sessionStart);

          if (_queueTakes) {
            // the App reads its whole queue when it starts: every take must be there, whole
            final loadWatch = Stopwatch()..start();
            final reloaded = {
              for (final item in await FileUploadQueueStore(
                getApplicationDocumentsDirectory,
              ).loadAll())
                item.id: item,
            };
            final loadMs = loadWatch.elapsedMilliseconds;
            for (final MapEntry(key: id, value: size) in camera.queued.entries) {
              expect(reloaded[id], isNotNull, reason: '重新讀取佇列時找不到 $id（重開 App 會少一趟）');
              expect(File(reloaded[id]!.path!).lengthSync(), size, reason: '$id 在佇列裡變小了');
            }
            final before = (await DeviceHealth.read()).freeBytes;
            final count = camera.queued.length, bytes = camera.queuedBytes;
            await camera.clearQueue();
            final after = (await DeviceHealth.read()).freeBytes;
            _log(
              '待上傳佇列：$count 支、${bytes ~/ _mb} MB 全部讀得回來，重新讀取花 $loadMs ms；'
              '清掉後手機多出 ${before == null || after == null ? '?' : (after - before) ~/ _mb} MB',
            );
            expect(loadMs, lessThan(5000), reason: '讀 $count 支的佇列花了 $loadMs ms：重開 App 會卡住');
          }
          expect(
            takes,
            greaterThanOrEqualTo(_minutes * 60 ~/ (_takeSeconds + _gapSeconds + 10)),
            reason: '只錄了 $takes 趟：每趟花的時間比預期久很多',
          );
          readings.expectNotCritical();
          expect(
            camera.failures,
            isEmpty,
            reason:
                '$takes 趟裡相機 1 有 ${camera.failures.length} 趟沒錄成（現場那台手機的那幾趟影片會不見）：\n'
                '${camera.failures.join('\n')}',
          );
        } finally {
          await camera.dispose();
          // never leave test takes in the queue: the App would try to upload them
          await camera.clearQueue();
          await keepScreenOn(false);
        }
      },
      timeout: _runTimeout,
      skip: !runSession || const bool.fromEnvironment('SKIP_SERVER'),
    );
  });

  showResultsAtEnd();
}
