// Room checks against the real server: several "phones" in one App, each with the App's own
// RecordController and its own WebSocket, open a room, join it, start and stop a take together,
// drop the connection and come back, kick a camera.
//
// Rooms live only in the server's memory: these checks write nothing to its database. They never
// send a sync report and never upload (both would be kept on the server).
//
// Used by iphone_device_test.dart. The bodies are plain functions so that they can also be run
// from a Mac or Linux test against a local server while working on them.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// The key LastHostRoomStore keeps the host's room under (last_host_room_store.dart). A test host
/// would overwrite the phone's own entry, so it is put back afterwards.
const _lastHostRoomKey = 'record_last_host_room';

class _NotLoggedIn extends AuthNotifier {
  @override
  AuthState build() => AuthState.unauthenticated();
}

/// One phone in a test room. Its upload queue is in memory only: the phone's real queue is never
/// read, so nothing of it is uploaded.
class TestPhone {
  TestPhone._(this.name, this._container);

  final String name;
  final ProviderContainer _container;

  /// The connection the controller opened last (dropped on purpose in [rejoinsAfterDrop]).
  WebSocketChannel? lastChannel;

  /// How many times this phone's connection dropped and it started rejoining its room.
  int drops = 0;

  RecordController get controller => _container.read(recordControllerProvider.notifier);
  RecordState get state => _container.read(recordControllerProvider);

  /// [backend] and [queueStore] replace the server's upload API and the phone's queue (by default
  /// the real API, never called, and a queue in memory).
  static TestPhone open(
    String name, {
    Future<int?> Function()? readFreeStorage,
    BackendInterface? backend,
    UploadQueueStore? queueStore,
  }) {
    late final TestPhone phone;
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_NotLoggedIn.new),
        uploadQueueStoreProvider.overrideWithValue(queueStore ?? InMemoryUploadQueueStore()),
        if (backend != null) backendProvider.overrideWithValue(backend),
        recordControllerProvider.overrideWith(
          (ref) => RecordController(
            ref,
            connectChannel: (uri) => phone.lastChannel = WebSocketChannel.connect(uri),
            readFreeStorage: readFreeStorage,
          ),
        ),
      ],
    );
    phone = TestPhone._(name, container);
    container.listen(recordControllerProvider, (previous, next) {
      if (next.isReconnecting && previous?.isReconnecting != true) phone.drops++;
    });
    return phone;
  }

  /// Waits (real time) until [ok] holds; fails with [what] and this phone's state otherwise.
  Future<void> until(
    bool Function(RecordState s) ok,
    String what, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (!ok(state)) {
      if (DateTime.now().isAfter(deadline)) {
        fail(
          '$name：$what（等了 ${timeout.inSeconds} 秒）。現在 status=${state.status.name}，'
          '房號=${state.roomId}，錯誤=${state.error}',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  void close() {
    try {
      controller.leaveRoom();
    } catch (_) {}
    _container.dispose();
  }
}

/// Opens phones for one check and always closes them (and puts the phone's own last-host-room
/// entry back), even when the check fails.
Future<void> withPhones(
  Future<void> Function(TestPhone Function(String name) open) body, {
  Future<int?> Function()? readFreeStorage,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final savedHostRoom = prefs.getString(_lastHostRoomKey);
  final phones = <TestPhone>[];
  try {
    await body((name) {
      final phone = TestPhone.open(name, readFreeStorage: readFreeStorage);
      phones.add(phone);
      return phone;
    });
  } finally {
    for (final phone in phones.reversed) {
      phone.close();
    }
    // leaveRoom clears the entry a moment later (unawaited): let it, then put the phone's own back
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (savedHostRoom == null) {
      await prefs.remove(_lastHostRoomKey);
    } else {
      await prefs.setString(_lastHostRoomKey, savedHostRoom);
    }
  }
}

void log(String message) => _log(message);

void _log(String message) {
  // ignore: avoid_print
  print('[iPhone 測試] $message');
}

/// A host opens a room for [cameras] cameras and has its number.
Future<String> openRoom(TestPhone host, {int cameras = 1}) => _openRoom(host, cameras: cameras);

/// A camera joins [roomId] as camera [cameraIndex] + 1, and the host sees it.
Future<void> joinRoom(TestPhone host, TestPhone camera, String roomId, int cameraIndex) =>
    _join(host, camera, roomId, cameraIndex);

Future<String> _openRoom(TestPhone host, {int cameras = 1}) async {
  host.controller.createRoom(cameras);
  await host.until((s) => s.status == RecordStatus.ready && s.roomId != null, '開不了房間');
  return host.state.roomId!;
}

Future<void> _join(TestPhone host, TestPhone camera, String roomId, int cameraIndex) async {
  camera.controller.joinRoom(roomId, cameraIndex);
  await camera.until((s) => s.status == RecordStatus.ready, '加入不了房間 $roomId');
  await host.until(
    (s) => s.members.any((m) => m.cameraIndex == cameraIndex),
    '房主沒看到相機 ${cameraIndex + 1} 加入',
  );
}

Future<void> _clockSynced(TestPhone phone) =>
    phone.until((_) => phone.controller.clockRttMs != null, '跟伺服器對不上時間（沒有收到 sync 回覆）');

// ---------------------------------------------------------------------------------------------

/// The host gets a 3-digit room number and the server clock to within half a round trip.
Future<void> opensRoomAndSyncsClock({Future<int?> Function()? readFreeStorage}) =>
    withPhones((open) async {
      final host = open('房主');
      final roomId = await _openRoom(host);
      expect(roomId, matches(RegExp(r'^\d{3}$')), reason: '房號應該是 3 位數字');
      await _clockSynced(host);
      // the round of 5 probes keeps the fastest; give it a moment to finish
      await Future<void>.delayed(const Duration(seconds: 1));
      final rtt = host.controller.clockRttMs!;
      final offset = host.controller.serverNow().difference(DateTime.now().toUtc()).inMilliseconds;
      _log('房號 $roomId；跟伺服器來回 $rtt ms（時間誤差最多約 ${rtt ~/ 2} ms）；手機比伺服器慢 $offset ms');
      expect(rtt, lessThan(1000), reason: '來回超過 1 秒：網路太慢，同步開始會不準');
    }, readFreeStorage: readFreeStorage);

/// A camera joins with the room number; both sides see it, and it takes the host's FPS.
Future<void> cameraJoinsAndFollowsFps({Future<int?> Function()? readFreeStorage}) =>
    withPhones((open) async {
      final host = open('房主');
      final roomId = await _openRoom(host);
      host.controller.setFps(30);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final camera = open('相機 1');
      await _join(host, camera, roomId, 0);
      expect(camera.state.roomId, roomId);
      expect(camera.state.myCameraIndex, 0);
      expect(camera.state.role, RecordRole.slave);
      await camera.until((s) => s.fps == 30, '相機沒有跟著房主改成 30 fps');
      expect(host.state.members, hasLength(2), reason: '房主看到的成員數不對');
    }, readFreeStorage: readFreeStorage);

/// What a camera does with its real camera during [syncedStartAndStop] (see iphone_device_test).
abstract interface class SyncedCamera {
  /// Everything before the start: open, lock the orientation, prepare.
  Future<void> prepare();

  /// Starts recording; returns how long the call took (ms), or null when the camera failed and
  /// the camera keeps that failure to report itself.
  Future<int?> start();

  /// Stops recording; returns the video's length, or null as for [start].
  Future<Duration?> stop();
}

/// What one synced take measured.
typedef SyncedTake = ({
  int leadMs,
  List<int> startLateMs,
  List<int> stopLateMs,
  int? startCallMs,
  Duration? length,
});

/// A host and two cameras in a 2-camera room, all with the server clock.
Future<({TestPhone host, TestPhone a, TestPhone b})> _twoCameraRoom(
  TestPhone Function(String name) open,
) async {
  final host = open('房主');
  final roomId = await _openRoom(host, cameras: 2);
  final a = open('相機 1');
  final b = open('相機 2');
  await _join(host, a, roomId, 0);
  await _join(host, b, roomId, 1);
  for (final phone in [host, a, b]) {
    await _clockSynced(phone);
  }
  return (host: host, a: a, b: b);
}

/// The host starts a take of [seconds] and stops it: both cameras get the same take id and start
/// time, and each reaches that time on its own clock within a few ms; the same for the stop. With
/// [cameraA], camera 1 also records with the real camera.
Future<SyncedTake> _syncedTake(
  TestPhone host,
  TestPhone a,
  TestPhone b, {
  SyncedCamera? cameraA,
  int seconds = 3,
}) async {
  await cameraA?.prepare();

  host.controller.startRecording();
  for (final phone in [host, a, b]) {
    await phone.until((s) => s.status == RecordStatus.recording, '沒收到開始錄影');
  }
  final session = a.state.recordingSessionId;
  expect(session, isNotNull);
  expect(b.state.recordingSessionId, session, reason: '兩台相機的這一趟 id 不一樣，影片會分到不同場次');
  final start = a.controller.scheduledStartTime;
  expect(start, isNotNull, reason: '伺服器沒排開始時間');
  expect(b.controller.scheduledStartTime, start, reason: '兩台相機的開始時間不一樣');
  final leadMs = start!.difference(a.controller.serverNow()).inMilliseconds;
  expect(leadMs, greaterThan(300), reason: '收到開始時離開始只剩 $leadMs ms：網路太慢，相機來不及準備');

  // both cameras wait for the start at the same time, as the camera view does
  final startLate = await Future.wait([
    for (final phone in [a, b])
      phone.controller
          .waitForScheduledStart(isCancelled: () => false)
          .then((_) => phone.controller.msLate(start)!),
  ]);
  final startCallMs = await cameraA?.start();
  for (final late in startLate) {
    expect(late, inInclusiveRange(-5, 50), reason: '比排定的開始時間晚了 $late ms');
  }

  await Future<void>.delayed(Duration(seconds: seconds));
  host.controller.stopRecording();
  for (final phone in [host, a, b]) {
    await phone.until((s) => s.status != RecordStatus.recording, '沒收到停止錄影');
  }
  final stop = a.controller.scheduledStopTime;
  expect(b.controller.scheduledStopTime, stop, reason: '兩台相機的停止時間不一樣');
  final stopLate = await Future.wait([
    for (final phone in [a, b])
      phone.controller
          .waitForScheduledStop(isCancelled: () => false)
          .then((_) => stop == null ? 0 : phone.controller.msLate(stop)!),
  ]);
  final length = await cameraA?.stop();
  for (final late in stopLate) {
    expect(late, inInclusiveRange(-5, 50), reason: '比排定的停止時間晚了 $late ms');
  }
  if (length != null) {
    expect(
      length.inMilliseconds,
      greaterThan(seconds * 1000 - 500),
      reason: '相機 1 的影片只有 $length，沒錄到整趟（$seconds 秒）',
    );
  }
  expect(host.state.error, isNull, reason: '房主收到提醒：${host.state.error}（應該兩台都有這一趟）');
  return (
    leadMs: leadMs,
    startLateMs: startLate,
    stopLateMs: stopLate,
    startCallMs: startCallMs,
    length: length,
  );
}

/// The two-camera long jump: a host and two cameras start and stop one take together.
Future<void> syncedStartAndStop({
  SyncedCamera? cameraA,
  Future<int?> Function()? readFreeStorage,
}) => withPhones((open) async {
  final (:host, :a, :b) = await _twoCameraRoom(open);
  final take = await _syncedTake(host, a, b, cameraA: cameraA);
  _log(
    '開始：提前 ${take.leadMs} ms 收到；相機 1 晚 ${take.startLateMs[0]} ms、'
    '相機 2 晚 ${take.startLateMs[1]} ms'
    '${take.startCallMs == null ? '' : '；相機 1 開錄花了 ${take.startCallMs} ms'}',
  );
  _log(
    '停止：相機 1 晚 ${take.stopLateMs[0]} ms、相機 2 晚 ${take.stopLateMs[1]} ms'
    '${take.length == null ? '' : '；相機 1 的影片 ${take.length!.inMilliseconds} ms'}',
  );
}, readFreeStorage: readFreeStorage);

/// A recording session as in the field: one room kept open for [total], the host starting a take of
/// [takeSeconds] every [takeSeconds] + [gapSeconds]. Every take must start and stop on time and no
/// phone may drop out of the room. [afterTake] gets each take (numbered from 1) and the round trip
/// of camera 1's clock probe, and may add its own checks. Returns how many takes were recorded.
Future<int> recordingSession({
  required SyncedCamera cameraA,
  required Duration total,
  int takeSeconds = 15,
  int gapSeconds = 20,
  Future<void> Function(int number, SyncedTake take, int? rttMs)? afterTake,
  Future<int?> Function()? readFreeStorage,
}) async {
  var takes = 0;
  await withPhones((open) async {
    final (:host, :a, :b) = await _twoCameraRoom(open);
    final watch = Stopwatch()..start();
    while (watch.elapsed < total) {
      final number = ++takes;
      final SyncedTake take;
      try {
        take = await _syncedTake(host, a, b, cameraA: cameraA, seconds: takeSeconds);
      } catch (error) {
        fail('第 $number 趟（第 ${watch.elapsed.inMinutes} 分鐘）：$error');
      }
      for (final phone in [host, a, b]) {
        expect(phone.drops, 0, reason: '${phone.name} 在第 $number 趟以前斷線重連過 ${phone.drops} 次');
      }
      await afterTake?.call(number, take, a.controller.clockRttMs);
      await Future<void>.delayed(Duration(seconds: gapSeconds));
    }
  }, readFreeStorage: readFreeStorage);
  return takes;
}

/// A camera whose connection drops (walked out of Wi-Fi, server restart) goes back into its room
/// by itself, as the same camera, and the host does not see it twice.
Future<void> rejoinsAfterDrop({Future<int?> Function()? readFreeStorage}) =>
    withPhones((open) async {
      final host = open('房主');
      final roomId = await _openRoom(host);
      final camera = open('相機 1');
      await _join(host, camera, roomId, 0);
      final dropped = camera.lastChannel!;
      await dropped.sink.close();
      await camera.until(
        (s) =>
            !identical(camera.lastChannel, dropped) &&
            !s.isReconnecting &&
            s.status == RecordStatus.ready &&
            s.roomId == roomId,
        '斷線後沒有自己回到房間',
        timeout: const Duration(seconds: 30),
      );
      expect(camera.state.myCameraIndex, 0, reason: '回來後相機編號變了');
      await host.until(
        (s) => s.members.where((m) => m.cameraIndex == 0).length == 1,
        '房主看到的相機 1 不是剛好一台',
      );
    }, readFreeStorage: readFreeStorage);

/// The host takes a camera out of the room: the camera leaves and is told why.
Future<void> hostKicksCamera({Future<int?> Function()? readFreeStorage}) =>
    withPhones((open) async {
      final host = open('房主');
      final roomId = await _openRoom(host);
      final camera = open('相機 1');
      await _join(host, camera, roomId, 0);
      final memberId = camera.state.myMemberId;
      expect(memberId, isNotNull, reason: '相機不知道自己在房間裡的 id');
      host.controller.kickMember(memberId!);
      await camera.until((s) => s.roomId == null, '被踢出後還在房間裡');
      expect(camera.state.error, 'kickedByHost');
      await host.until((s) => s.members.every((m) => m.cameraIndex != 0), '房主還看得到被踢出的相機');
    }, readFreeStorage: readFreeStorage);

/// A room number nobody opened: the phone is told, and is not left half in a room.
Future<void> unknownRoomIsRefused({Future<int?> Function()? readFreeStorage}) =>
    withPhones((open) async {
      // room numbers are 3 digits, so this one can never exist
      final camera = open('相機 1');
      camera.controller.joinRoom('ZZZ', 0);
      await camera.until((s) => s.error != null, '沒有說找不到房間');
      expect(camera.state.error, contains('找不到房間'));
      expect(camera.state.roomId, isNull);
      expect(camera.state.status, RecordStatus.idle);
    }, readFreeStorage: readFreeStorage);

/// Whether the server answers at all (so the room checks can say "no network" plainly).
Future<void> serverReachable(String apiBaseUrl) async {
  final host = Uri.parse(apiBaseUrl).host;
  try {
    final found = await InternetAddress.lookup(host).timeout(const Duration(seconds: 10));
    expect(found, isNotEmpty);
  } on Object catch (error) {
    fail('連不到伺服器 $host（$error）：手機有連上網路嗎？');
  }
}
