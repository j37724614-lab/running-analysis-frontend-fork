// Load test for the native iOS App: what only shows after half an hour of recording. The quick
// checks are in iphone_device_test.dart; run those first.
//
//   flutter drive --profile --driver=test_driver/integration_test.dart \
//     --target=integration_test/iphone_stress_test.dart -d <iPhone id>
//
// Two runs, each STRESS_MINUTES long (default 30, so about an hour for both):
//
// 1. One take recorded without stopping, as when a camera is left running through a jump
//    session. Every 30 s it reads the heat, the battery, the App's memory and the space left; the
//    take must not stop by itself, iOS must not shut the camera off for heat, the video must be
//    as long as the time recorded, and it must fit the server's 2 GB upload limit. Afterwards the file is read the way an upload sends it
//    (streamed): the App's memory must not grow with the size of the file.
// 2. A recording session: a room with a host and two cameras kept open, a take of
//    STRESS_TAKE_SECONDS (default 15) started every STRESS_TAKE_SECONDS + STRESS_GAP_SECONDS
//    (default 20), camera 1 recording with the real camera. Every take must start and stop on
//    time (the same 50 ms as the quick checks), no phone may drop out of the room, the App's memory
//    must not keep growing take after take, and the deleted takes must give their space back.
//    Talks to the real server (rooms in memory only; nothing uploaded, nothing in its database).
//
// Options (--dart-define=NAME=value):
//   STRESS_MINUTES=30        how long each run lasts
//   STRESS_TEST=all          long | session | all
//   STRESS_TAKE_SECONDS=15   STRESS_GAP_SECONDS=20   (the session's rhythm)
//   STRESS_PHOTOS=true       also save the long take to Photos (several GB; delete it afterwards)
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

import 'on_phone.dart';
import 'room_checks.dart';

const _minutes = int.fromEnvironment('STRESS_MINUTES', defaultValue: 30);
const _which = String.fromEnvironment('STRESS_TEST', defaultValue: 'all');
const _takeSeconds = int.fromEnvironment('STRESS_TAKE_SECONDS', defaultValue: 15);
const _gapSeconds = int.fromEnvironment('STRESS_GAP_SECONDS', defaultValue: 20);
const _savePhotos = bool.fromEnvironment('STRESS_PHOTOS');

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

  @override
  Future<void> prepare() async {
    var controller = _controller;
    if (controller == null) {
      final (:back, :lenses) = await backCameras();
      controller = _controller = await openAsRecordPage(back[lenses.main]);
    }
    final orientation =
        landscapeCaptureOrientation(controller.value.deviceOrientation) ??
        DeviceOrientation.landscapeRight;
    await controller.lockCaptureOrientation(orientation);
    await controller.prepareForVideoRecording();
  }

  @override
  Future<int> start() async {
    final watch = Stopwatch()..start();
    await _controller!.startVideoRecording().timeout(const Duration(seconds: 15));
    return watch.elapsedMilliseconds;
  }

  @override
  Future<Duration> stop() async {
    final take = await _controller!.stopVideoRecording().timeout(const Duration(seconds: 30));
    final file = File(take.path);
    try {
      videoBytes = file.lengthSync();
      return await videoDuration(take.path);
    } finally {
      await file.delete();
    }
  }

  Future<void> dispose() async => _controller?.dispose();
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

          expect(
            size,
            lessThan(_serverUploadLimit),
            reason:
                '這一趟 ${(size / _mb).round()} MB，超過伺服器一次能收的 2 GB：傳不上去。'
                '一趟最多錄約 $minutesPer2Gb 分鐘',
          );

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
        int? memoryAfterFirst, freeAfterFirst;
        try {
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
                '${take.stopLateMs.join('/')} ms、開錄花 ${take.startCallMs} ms、影片 '
                '${take.length?.inMilliseconds} ms（${camera.videoBytes ~/ _mb} MB）；來回 $rttMs ms',
              );
              final health = await readings.take('第 $number 趟後');
              // the first take's memory and space are the baseline: what a session adds after
              // that must not keep growing
              memoryAfterFirst ??= health.rssBytes;
              freeAfterFirst ??= health.freeBytes;
              final grown = health.rssBytes - memoryAfterFirst!;
              expect(
                grown,
                lessThan(_maxMemoryGrowth),
                reason: '第 $number 趟後 App 比第 1 趟後多用了 ${grown ~/ _mb} MB：每趟都留下東西沒放掉',
              );
              final free = health.freeBytes;
              if (free != null && freeAfterFirst != null) {
                final lost = freeAfterFirst! - free;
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
          expect(
            takes,
            greaterThanOrEqualTo(_minutes * 60 ~/ (_takeSeconds + _gapSeconds + 10)),
            reason: '只錄了 $takes 趟：每趟花的時間比預期久很多',
          );
          readings.expectNotCritical();
        } finally {
          await camera.dispose();
          await keepScreenOn(false);
        }
      },
      timeout: _runTimeout,
      skip: !runSession || const bool.fromEnvironment('SKIP_SERVER'),
    );
  });

  showResultsAtEnd();
}
