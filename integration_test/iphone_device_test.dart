// On-phone checks for the native iOS App: what the unit tests in test/ cannot reach because it
// only exists on a real iPhone — the camera, the App's own Swift channels (AppDelegate.swift), the
// Documents folder, Photos, the speaker and the accelerometer.
//
// Run on a Mac with the iPhone connected (unlocked, held landscape, back camera uncovered):
//
//   flutter drive --profile --driver=test_driver/integration_test.dart \
//     --target=integration_test/iphone_device_test.dart -d <iPhone id>      (`flutter devices`)
//
// - `flutter drive`, not `flutter test`: `flutter test` never publishes the VM service port, so it
//   cannot reach a phone over Wi-Fi and can hang on "Dart VM Service was not discovered".
// - --profile: a debug build on iOS 26 can sit on its launch screen waiting for the Mac to let its
//   code run ("Flutter Driver extension is taking a long time"); a profile build needs no help.
// - Allow "find devices on your local network" on the phone.
// - The phone shows the progress (test_progress_screen.dart) and, at the end, the results; each
//   step is also logged with the prefix [iPhone 測試] (Mac Console app, search for it).
// - Without the Mac link at all: `flutter run --release -t integration_test/iphone_device_test.dart
//   -d <iPhone id>`, then read the results on the phone.
//
// - The first run asks for the camera and "Add to Photos" permissions on the phone: tap Allow.
// - It puts one short test clip (about 2 s) into Photos; delete it afterwards.
// - It leaves nothing else behind: its queue items, files and settings are cleaned up.
// - Skip the Photos check with --dart-define=SKIP_PHOTOS=true.
//
// The room checks (room_checks.dart) talk to the real server: three "phones" inside this App
// open a room, join, start and stop a take together, drop the connection, kick. Rooms are kept in
// the server's memory only; nothing is uploaded and nothing is written to its database. Without a
// network, skip them with --dart-define=SKIP_SERVER=true.
//
// Still by hand (IOS_FIELD_TEST_CHECKLIST.md): several real phones, uploads and analysis, and the
// App really going to the background (another App, a call, the lock screen).
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show runApp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/camera_lifecycle.dart';
import 'package:frontend/feature/record/camera_specs/camera_track.dart';
import 'package:frontend/feature/record/level/camera_level_helper.dart';
import 'package:frontend/feature/record/lens/back_lens_ids.dart';
import 'package:frontend/feature/record/lens/lens_zoom.dart';
import 'package:frontend/feature/record/photos_backup/keep_takes_in_photos.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup.dart';
import 'package:frontend/feature/record/storage/free_storage.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store_io.dart';
import 'package:frontend/utils/api.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'room_checks.dart';
import 'test_progress_screen.dart';

const _skipPhotos = bool.fromEnvironment('SKIP_PHOTOS');
const _skipServer = bool.fromEnvironment('SKIP_SERVER');
const _serverTimeout = Timeout(Duration(minutes: 2));
const _fps = 60; // what the record room asks for by default
const _cameraTimeout = Timeout(Duration(minutes: 3)); // the first run waits for the permission tap

final bool _notIPhone = !Platform.isIOS;

/// Shown on the phone while the checks run (test_progress_screen.dart).
final _progress = TestProgress();
String _currentSection = '';

/// A group of checks that only runs on an iPhone.
void _section(String title, void Function() body) {
  _currentSection = title;
  group(title, skip: _notIPhone ? '只在 iPhone 上跑' : null, body);
}

/// One check: it puts the progress screen up first, then reports how it went.
void _check(
  String name,
  Future<void> Function(WidgetTester tester) body, {
  Timeout? timeout,
  bool skip = false,
}) {
  final label = '$_currentSection｜$name';
  if (!_notIPhone) {
    skip ? _progress.declareSkipped(label) : _progress.declare();
  }
  testWidgets(
    name,
    (tester) async {
      _progress.begin(label);
      await tester.pumpWidget(TestProgressScreen(_progress));
      try {
        await body(tester);
      } catch (error) {
        _progress.fail(error);
        await tester.pump();
        rethrow;
      }
      _progress.end();
      await tester.pump();
    },
    timeout: timeout,
    skip: skip,
  );
}

/// The running check has nothing to test on this phone.
void _skipThis(String reason) {
  _progress.skipCurrent(reason);
  markTestSkipped(reason);
}

/// The camera as the record page opens it (record_camera_view.dart, _openCamera).
Future<CameraController> _openAsRecordPage(CameraDescription camera, {int fps = _fps}) async {
  final controller = CameraController(
    camera,
    ResolutionPreset.veryHigh,
    fps: fps,
    enableAudio: false,
    imageFormatGroup: ImageFormatGroup.jpeg,
  );
  await controller.initialize().timeout(const Duration(minutes: 2));
  return controller;
}

/// The back cameras and which one is the main lens / the ultra-wide, as the record page picks them.
Future<({List<CameraDescription> back, BackLenses lenses})> _backCameras() async {
  final back = (await availableCameras())
      .where((camera) => camera.lensDirection == CameraLensDirection.back)
      .toList();
  final ids = await readBackLensIds();
  final lenses = BackLenses.pick(
    [for (final camera in back) camera.name],
    mainId: ids.main,
    ultraWideId: ids.ultraWide,
  );
  return (back: back, lenses: lenses);
}

/// One take as the record page records it: locked landscape, prepared, [seconds] long.
Future<XFile> _recordTake(CameraController controller, {int seconds = 2}) async {
  final orientation =
      landscapeCaptureOrientation(controller.value.deviceOrientation) ??
      DeviceOrientation.landscapeRight;
  await controller.lockCaptureOrientation(orientation);
  await controller.prepareForVideoRecording();
  await controller.startVideoRecording().timeout(const Duration(seconds: 15));
  await Future<void>.delayed(Duration(seconds: seconds));
  final file = await controller.stopVideoRecording().timeout(const Duration(seconds: 30));
  await controller.unlockCaptureOrientation();
  return file;
}

Future<Duration> _videoDuration(String path) async {
  final player = VideoPlayerController.file(File(path));
  try {
    await player.initialize().timeout(const Duration(seconds: 20));
    return player.value.duration;
  } finally {
    await player.dispose();
  }
}

/// Records [seconds] with [camera] and checks the file: there, long enough, and not too small.
/// Returns its size in bytes.
Future<int> _recordAndCheck(
  CameraController camera, {
  required int seconds,
  String what = '',
}) async {
  final take = await _recordTake(camera, seconds: seconds);
  final file = File(take.path);
  try {
    final size = file.lengthSync();
    expect(size, greaterThan(seconds * 100 * 1024), reason: '$what影片太小（$size bytes）');
    final duration = await _videoDuration(take.path);
    expect(
      duration.inMilliseconds,
      inInclusiveRange(seconds * 1000 - 500, seconds * 1000 + 1500),
      reason: '$what影片長度 $duration，應該約 $seconds 秒',
    );
    return size;
  } finally {
    if (file.existsSync()) await file.delete();
  }
}

/// Camera 1 of the synced take, recording with the real camera as the record page does.
class _RealCamera implements SyncedCamera {
  CameraController? _controller;

  @override
  Future<void> prepare() async {
    final (:back, :lenses) = await _backCameras();
    final controller = _controller = await _openAsRecordPage(back[lenses.main]);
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
    try {
      return await _videoDuration(take.path);
    } finally {
      await File(take.path).delete();
    }
  }

  Future<void> dispose() async => _controller?.dispose();
}

RecordingSnapshot _snapshot() => RecordingSnapshot(
  runSessionId: 'itest',
  runnerId: 'itest',
  recordedAt: DateTime.now(),
  cameraIndex: 0,
  cameraCount: 1,
  fps: _fps,
  note: 'integration test',
  isLongJump: true,
);

void main() {
  // fullyLive: draw every frame, so the progress screen keeps updating while a check waits on the
  // camera (the default only draws when a test pumps)
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  _section('App 自己的 iOS 通道（AppDelegate.swift）', () {
    _check('剩餘空間讀得到，而且合理', (tester) async {
      final free = await readFreeStorageBytes();
      expect(free, isNotNull, reason: 'running_analysis/storage_space 沒有回應：空間警告不會出現');
      expect(free, greaterThan(0));
      expect(free, lessThan(4 * 1024 * 1024 * 1024 * 1024), reason: '超過 4 TB，單位可能錯了');
    });

    _check('螢幕常亮的開關有回應', (tester) async {
      // setScreenAwake() swallows errors, so call the channel itself: a missing handler throws here
      const channel = MethodChannel('running_analysis/screen_awake');
      await channel.invokeMethod<void>('setEnabled', {'enabled': true});
      await channel.invokeMethod<void>('setEnabled', {'enabled': false});
    });

    _check('主鏡頭和超廣角找得到，而且是相機外掛認得的鏡頭', (tester) async {
      final ids = await readBackLensIds();
      final names = [
        for (final camera in await availableCameras())
          if (camera.lensDirection == CameraLensDirection.back) camera.name,
      ];
      expect(ids.main, isNotNull, reason: 'running_analysis/camera_lenses 沒有回答主鏡頭');
      expect(names, contains(ids.main), reason: '主鏡頭的 id 跟相機外掛的名稱對不上，1x 會開錯鏡頭');
      if (ids.ultraWide != null) {
        expect(names, contains(ids.ultraWide), reason: '超廣角的 id 跟相機外掛的名稱對不上，0.5x 會開錯鏡頭');
      }
      // ignore: avoid_print
      print('後置鏡頭：$names；主鏡頭 ${ids.main}；超廣角 ${ids.ultraWide ?? '（沒有）'}');
    });
  });

  _section('相機（照錄影頁的開法）', () {
    _check('主鏡頭用 1080p、60 fps、不收音打得開', (tester) async {
      final (:back, :lenses) = await _backCameras();
      expect(back, isNotEmpty, reason: '找不到後置鏡頭');
      final controller = await _openAsRecordPage(back[lenses.main]);
      try {
        final size = controller.value.previewSize!;
        expect({size.width.round(), size.height.round()}, {1920, 1080}, reason: '畫面不是 1080p');
        final specs = await readCameraSpecs(controller);
        expect(specs?.fps, _fps);
      } finally {
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('0.5x 超廣角打得開（有超廣角的 iPhone）', (tester) async {
      final (:back, :lenses) = await _backCameras();
      if (lenses.ultraWide == null) {
        _skipThis('這支 iPhone 沒有超廣角');
        return;
      }
      final controller = await _openAsRecordPage(back[lenses.ultraWide!]);
      await controller.dispose();
    }, timeout: _cameraTimeout);

    _check('主鏡頭可以放大到 2x', (tester) async {
      final (:back, :lenses) = await _backCameras();
      final controller = await _openAsRecordPage(back[lenses.main]);
      try {
        expect(await controller.getMaxZoomLevel(), greaterThanOrEqualTo(LensZoom.maxZoom));
        await controller.setZoomLevel(LensZoom.maxZoom);
        await controller.setZoomLevel(1.0);
      } finally {
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('錄一趟 2 秒：有檔案、長度對', (tester) async {
      final (:back, :lenses) = await _backCameras();
      final controller = await _openAsRecordPage(back[lenses.main]);
      try {
        final take = await _recordTake(controller);
        final file = File(take.path);
        expect(file.existsSync(), isTrue);
        expect(file.lengthSync(), greaterThan(200 * 1024), reason: '2 秒 1080p 不該小於 200 KB');
        final duration = await _videoDuration(take.path);
        expect(duration.inMilliseconds, inInclusiveRange(1500, 3500), reason: '影片長度 $duration');
        await file.delete();
      } finally {
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('同一個相機連錄 3 趟都正常（連續錄影）', (tester) async {
      final (:back, :lenses) = await _backCameras();
      final controller = await _openAsRecordPage(back[lenses.main]);
      try {
        for (var take = 1; take <= 3; take++) {
          final file = File((await _recordTake(controller, seconds: 1)).path);
          expect(file.lengthSync(), greaterThan(50 * 1024), reason: '第 $take 趟');
          await file.delete();
        }
      } finally {
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('放開相機再馬上打開 3 次（切到背景再回來）都打得開', (tester) async {
      // the record page lets the camera go in the background and opens it on return; right after,
      // iOS can still hold it for a moment (camera_lifecycle.dart retries 3 times)
      final (:back, :lenses) = await _backCameras();
      for (var round = 1; round <= 3; round++) {
        final controller = await _openAsRecordPage(back[lenses.main]);
        expect(controller.value.isInitialized, isTrue, reason: '第 $round 次');
        await controller.dispose();
      }
      final last = await _openAsRecordPage(back[lenses.main]);
      try {
        final file = File((await _recordTake(last, seconds: 1)).path);
        expect(file.lengthSync(), greaterThan(50 * 1024), reason: '重開後錄不到影片');
        await file.delete();
      } finally {
        await last.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('換 FPS（30 → 60）重開相機', (tester) async {
      final (:back, :lenses) = await _backCameras();
      for (final fps in [30, 60]) {
        final controller = await _openAsRecordPage(back[lenses.main], fps: fps);
        expect((await readCameraSpecs(controller))?.fps, fps);
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('0.5x 超廣角錄一趟 2 秒', (tester) async {
      final (:back, :lenses) = await _backCameras();
      if (lenses.ultraWide == null) {
        _skipThis('這支 iPhone 沒有超廣角');
        return;
      }
      final controller = await _openAsRecordPage(back[lenses.ultraWide!]);
      try {
        await _recordAndCheck(controller, seconds: 2, what: '超廣角：');
      } finally {
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('放大到 2x 時錄一趟 2 秒', (tester) async {
      final (:back, :lenses) = await _backCameras();
      final controller = await _openAsRecordPage(back[lenses.main]);
      try {
        await controller.setZoomLevel(LensZoom.maxZoom);
        await _recordAndCheck(controller, seconds: 2, what: '2x：');
      } finally {
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);

    _check('錄一趟 30 秒（一次完整試跳的長度）：長度對、算出每分鐘多大', (tester) async {
      final (:back, :lenses) = await _backCameras();
      final controller = await _openAsRecordPage(back[lenses.main]);
      try {
        final freeBefore = await readFreeStorageBytes();
        final size = await _recordAndCheck(controller, seconds: 30, what: '30 秒：');
        final mbPerMinute = size * 2 / (1024 * 1024);
        // ignore: avoid_print
        print(
          '[iPhone 測試] 30 秒 1080p $_fps fps = ${(size / 1024 / 1024).toStringAsFixed(1)} MB，'
          '每分鐘約 ${mbPerMinute.toStringAsFixed(0)} MB；錄之前剩 '
          '${freeBefore == null ? '?' : (freeBefore / 1024 / 1024 / 1024).toStringAsFixed(1)} GB',
        );
        expect(mbPerMinute, lessThan(1024), reason: '每分鐘超過 1 GB，手機空間會很快用完');
      } finally {
        await controller.dispose();
      }
    }, timeout: _cameraTimeout);
  });

  _section('錄好的影片去哪裡', () {
    _check('進待上傳佇列：搬進 Documents/upload_queue，重開 App 後還在', (tester) async {
      final (:back, :lenses) = await _backCameras();
      final controller = await _openAsRecordPage(back[lenses.main]);
      late XFile take;
      try {
        take = await _recordTake(controller, seconds: 1);
      } finally {
        await controller.dispose();
      }
      final id = 'itest_${DateTime.now().millisecondsSinceEpoch}';
      final size = File(take.path).lengthSync();
      final store = FileUploadQueueStore(getApplicationDocumentsDirectory);
      try {
        final stored = await store.save(
          PendingVideoUpload(
            id: id,
            snapshot: _snapshot(),
            path: take.path,
            sizeInBytes: size,
            filename: 'itest.mp4',
            mimeType: 'video/mp4',
          ),
        );
        final documents = (await getApplicationDocumentsDirectory()).path;
        expect(stored.path, '$documents/upload_queue/$id.video');
        expect(File(take.path).existsSync(), isFalse, reason: '原檔要搬走，手機只留一份');
        expect(File(stored.path!).lengthSync(), size);

        // a new store reads the folder again, as the App does when it starts
        final reopened = await FileUploadQueueStore(getApplicationDocumentsDirectory).loadAll();
        final found = reopened.where((item) => item.id == id).toList();
        expect(found, hasLength(1), reason: '重開後佇列裡找不到這支影片');
        expect(found.single.sizeInBytes, size);
        expect(found.single.snapshot.fps, _fps);
      } finally {
        await store.delete(id);
      }
    }, timeout: _cameraTimeout);

    _check(
      '存一份到相簿（「每一趟都存一份到相簿」用的同一條路）',
      (tester) async {
        final (:back, :lenses) = await _backCameras();
        final controller = await _openAsRecordPage(back[lenses.main]);
        late XFile take;
        try {
          take = await _recordTake(controller);
        } finally {
          await controller.dispose();
        }
        try {
          final result = await photosBackup.save(take.path);
          expect(
            result,
            PhotosBackupResult.inPhotos,
            reason: result == PhotosBackupResult.pending
                ? '相簿拒絕了：到「設定」→ 這個 App →「照片」允許「加入照片」，再跑一次'
                : '沒存進相簿',
          );
          expect(File(take.path).existsSync(), isTrue, reason: '存相簿不能動到原檔，佇列還要用');
        } finally {
          if (File(take.path).existsSync()) await File(take.path).delete();
        }
      },
      skip: _skipPhotos,
      timeout: _cameraTimeout,
    );

    _check('「每一趟都存一份到相簿」的設定記在手機上', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final before = prefs.getBool(KeepTakesInPhotosNotifier.prefKey);
      try {
        final first = ProviderContainer();
        first.listen(keepTakesInPhotosProvider, (_, _) {});
        await first.read(keepTakesInPhotosProvider.notifier).set(true);
        first.dispose();

        final again = ProviderContainer();
        again.listen(keepTakesInPhotosProvider, (_, _) {});
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(again.read(keepTakesInPhotosProvider), isTrue);
        again.dispose();
      } finally {
        // leave the phone's own choice as it was
        if (before == null) {
          await prefs.remove(KeepTakesInPhotosNotifier.prefKey);
        } else {
          await prefs.setBool(KeepTakesInPhotosNotifier.prefKey, before);
        }
      }
    });
  });

  _section('倒數聲與水平儀', () {
    _check('倒數嗶聲和開始音播得出來（靜音模式也要響）', (tester) async {
      final context = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();
      for (final asset in ['sounds/countdown_beep.wav', 'sounds/record_start.wav']) {
        final player = AudioPlayer();
        try {
          final done = player.onPlayerComplete.first;
          await player.play(AssetSource(asset), ctx: context);
          await done.timeout(const Duration(seconds: 5), onTimeout: () => fail('$asset 沒有播完'));
        } finally {
          await player.dispose();
        }
      }
    });

    _check('水平儀讀得到加速度計', (tester) async {
      final level = await CameraLevelHelper.instance.levelStream
          .firstWhere((data) => data.isAvailable)
          .timeout(const Duration(seconds: 5), onTimeout: () => fail('5 秒內沒有加速度計資料'));
      expect(level.roll.isFinite && level.pitch.isFinite, isTrue);
      // ignore: avoid_print
      print('水平儀：$level');
    });
  });

  _section('房間與同步（連正式伺服器）', () {
    _check(
      '連得到伺服器',
      (tester) async {
        await serverReachable(API.baseUrl);
      },
      skip: _skipServer,
      timeout: _serverTimeout,
    );

    _check(
      '開房間：拿到 3 位數房號，跟伺服器對上時間',
      (tester) async {
        await opensRoomAndSyncsClock();
      },
      skip: _skipServer,
      timeout: _serverTimeout,
    );

    _check(
      '第二支手機用房號加入：雙方都看得到，FPS 跟著房主',
      (tester) async {
        await cameraJoinsAndFollowsFps();
      },
      skip: _skipServer,
      timeout: _serverTimeout,
    );

    _check(
      '兩機同步開始與停止（相機 1 用真的相機錄）',
      (tester) async {
        final camera = _RealCamera();
        try {
          await syncedStartAndStop(cameraA: camera);
        } finally {
          await camera.dispose();
        }
      },
      skip: _skipServer,
      timeout: _cameraTimeout,
    );

    _check(
      '斷線後自己回到房間，房主不會看到兩台',
      (tester) async {
        await rejoinsAfterDrop();
      },
      skip: _skipServer,
      timeout: _serverTimeout,
    );

    _check(
      '房主把相機踢出房間',
      (tester) async {
        await hostKicksCamera();
      },
      skip: _skipServer,
      timeout: _serverTimeout,
    );

    _check(
      '輸入不存在的房號會被擋下',
      (tester) async {
        await unknownRoomIsRefused();
      },
      skip: _skipServer,
      timeout: _serverTimeout,
    );
  });

  testWidgets('（顯示結果）', (tester) async {
    _progress.finish();
    await tester.pumpWidget(TestProgressScreen(_progress));
    await Future<void>.delayed(const Duration(seconds: 3));
  }, skip: _notIPhone);

  // between tests the test binding shows "Test finished."; put the results back up for good
  tearDownAll(() {
    if (_notIPhone) return;
    try {
      runApp(TestProgressScreen(_progress));
    } catch (_) {
      // the results are in the log ([iPhone 測試]) and in the Mac's Terminal anyway
    }
  });
}
