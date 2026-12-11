// What the on-phone test files (iphone_device_test.dart, iphone_stress_test.dart) share: checks
// that report to the progress screen on the phone, the camera opened as the record page opens it,
// and the phone's heat, battery and memory.
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show runApp;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/lens/back_lens_ids.dart';
import 'package:frontend/feature/record/lens/lens_zoom.dart' show BackLenses;
import 'package:frontend/feature/record/storage/free_storage.dart';
import 'package:integration_test/integration_test.dart';
import 'package:video_player/video_player.dart';

import 'test_progress_screen.dart';

/// What the record room asks for by default.
const recordFps = 60;

/// A camera check may wait for the permission tap on the first run.
const cameraTimeout = Timeout(Duration(minutes: 3));

final bool notIPhone = !Platform.isIOS;

/// Shown on the phone while the checks run (test_progress_screen.dart).
final progress = TestProgress();
String _currentSection = '';

/// Call first in main(): draws every frame, so the progress screen keeps updating while a check
/// waits on the camera (the default only draws when a test pumps).
void startOnPhone() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
}

/// A group of checks that only runs on an iPhone.
void section(String title, void Function() body) {
  _currentSection = title;
  group(title, skip: notIPhone ? '只在 iPhone 上跑' : null, body);
}

/// One check: it puts the progress screen up first, then reports how it went.
void check(
  String name,
  Future<void> Function(WidgetTester tester) body, {
  Timeout? timeout,
  bool skip = false,
}) {
  final label = '$_currentSection｜$name';
  if (!notIPhone) {
    skip ? progress.declareSkipped(label) : progress.declare();
  }
  testWidgets(
    name,
    (tester) async {
      progress.begin(label);
      await tester.pumpWidget(TestProgressScreen(progress));
      try {
        await body(tester);
      } catch (error) {
        progress.fail(error);
        await tester.pump();
        rethrow;
      }
      progress.end();
      await tester.pump();
    },
    timeout: timeout,
    skip: skip,
  );
}

/// The running check has nothing to test on this phone.
void skipThis(String reason) {
  progress.skipCurrent(reason);
  markTestSkipped(reason);
}

/// Call last in main(): shows the results, and keeps them up after the run.
void showResultsAtEnd() {
  testWidgets('（顯示結果）', (tester) async {
    progress.finish();
    await tester.pumpWidget(TestProgressScreen(progress));
    await Future<void>.delayed(const Duration(seconds: 3));
  }, skip: notIPhone);

  // between tests the test binding shows "Test finished."; put the results back up for good
  tearDownAll(() {
    if (notIPhone) return;
    try {
      runApp(TestProgressScreen(progress));
    } catch (_) {
      // the results are in the log ([iPhone 測試]) and in the Mac's Terminal anyway
    }
  });
}

// ---------------------------------------------------------------------------------------------

/// The camera as the record page opens it (record_camera_view.dart, _openCamera).
Future<CameraController> openAsRecordPage(CameraDescription camera, {int fps = recordFps}) async {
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
Future<({List<CameraDescription> back, BackLenses lenses})> backCameras() async {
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

Future<Duration> videoDuration(String path) async {
  final player = VideoPlayerController.file(File(path));
  try {
    await player.initialize().timeout(const Duration(seconds: 60));
    return player.value.duration;
  } finally {
    await player.dispose();
  }
}

/// Keeps the screen on, as the record page does (a locked phone turns its camera off).
Future<void> keepScreenOn(bool on) => const MethodChannel(
  'running_analysis/screen_awake',
).invokeMethod<void>('setEnabled', {'enabled': on});

// ---------------------------------------------------------------------------------------------

/// How hot, charged and full the phone is (AppDelegate.swift, running_analysis/device_health).
class DeviceHealth {
  DeviceHealth._(this.values, this.rssBytes, this.freeBytes);

  final Map<Object?, Object?> values;

  /// Memory the App uses now (dart:io).
  final int rssBytes;

  /// Space left on the phone; null when unreadable.
  final int? freeBytes;

  static const _channel = MethodChannel('running_analysis/device_health');

  static Future<DeviceHealth> read() async {
    final values = await _channel.invokeMapMethod<Object?, Object?>('read') ?? const {};
    return DeviceHealth._(values, ProcessInfo.currentRss, await readFreeStorageBytes());
  }

  /// nominal → fair → serious → critical. From serious on iOS slows the phone down; at critical the
  /// camera may be shut off.
  String get thermal => values['thermal'] as String? ?? 'unknown';

  /// The main camera's own heat level: nominal, fair, serious, critical, shutdown (camera off).
  /// iOS names them AVCaptureSystemPressureLevelNominal and so on.
  String get cameraPressure {
    final raw = values['cameraPressure'] as String? ?? 'unknown';
    const prefix = 'AVCaptureSystemPressureLevel';
    return raw.startsWith(prefix) ? raw.substring(prefix.length).toLowerCase() : raw;
  }

  /// What iOS said about the camera, the media services and the App's state (AppDelegate.swift,
  /// CameraEventLog), oldest first.
  List<({DateTime at, String what})> get events => [
    for (final event in (values['events'] as List<Object?>? ?? const []).whereType<Map>())
      (
        at: DateTime.fromMillisecondsSinceEpoch((event['t'] as num).toInt()),
        what: event['what'] as String? ?? '?',
      ),
  ];

  /// [events] since [since], one line each with the time of day.
  List<String> eventsSince(DateTime since) => [
    for (final event in events)
      if (!event.at.isBefore(since)) '${clock(event.at)} ${event.what}',
  ];

  static String clock(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:'
      '${t.second.toString().padLeft(2, '0')}.${t.millisecond.toString().padLeft(3, '0')}';

  /// 0-100 %, null when unknown.
  int? get batteryPercent {
    final level = (values['battery'] as num?)?.toDouble() ?? -1;
    return level < 0 ? null : (level * 100).round();
  }

  bool get charging => values['charging'] == true;
  bool get lowPower => values['lowPower'] == true;

  /// How much more memory the App may use before iOS closes it.
  int? get memoryLeftBytes => (values['memoryLeftBytes'] as num?)?.toInt();

  static const _levels = ['nominal', 'fair', 'serious', 'critical', 'shutdown'];

  /// Higher is hotter; -1 when unknown.
  static int rank(String level) => _levels.indexOf(level);

  static String _mb(int? bytes) => bytes == null ? '?' : '${(bytes / 1024 / 1024).round()} MB';

  String describe() =>
      '溫度 $thermal（相機 $cameraPressure）、電量 ${batteryPercent ?? '?'}%'
      '${charging ? '（充電中）' : ''}${lowPower ? '（低耗電模式）' : ''}、'
      'App 用了 ${_mb(rssBytes)}、還能用 ${_mb(memoryLeftBytes)}、'
      '手機剩 ${freeBytes == null ? '?' : '${(freeBytes! / 1024 / 1024 / 1024).toStringAsFixed(1)} GB'}';
}
