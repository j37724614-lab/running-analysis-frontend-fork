import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/upload_seperately_status.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';

class _TestAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('token', 'tester');
}

/// Records what reaches the backend; `failUploads` makes the session call throw.
class _QueueBackend extends FakeBackendRepo {
  final List<int> uploadedCameras = [];
  final List<Map<String, Object?>> sessionCalls = [];
  bool failUploads = false;
  Completer<void>? holdUploads;

  @override
  Future<String> uploadVideo(int index, UploadVideoFile file) async {
    uploadedCameras.add(index);
    await holdUploads?.future;
    return '0000000a_cam${index + 1}';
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
    if (failUploads) throw Exception('network down');
    sessionCalls.add({
      'runnerId': runnerId,
      'runSessionId': runSessionId,
      'cameraIndex': cameraIndex,
      'cameraCount': cameraCount,
      'isLongJump': isLongJump,
      'runningDirection': runningDirection,
      'runwayWidthM': anchors?.runwayWidthM,
      'date': date,
    });
    return UploadSeperatelyStatus(
      runnerId: runnerId,
      runSessionId: runSessionId ?? 'new',
      unuploadedCameraIndexes: [],
      isAllUploaded: true,
    );
  }
}

/// Lets a test hold a save half-way, like a slow IndexedDB or disk write.
class _SlowSaveStore extends InMemoryUploadQueueStore {
  Completer<void>? holdSaves;

  @override
  Future<PendingVideoUpload> save(PendingVideoUpload item) async {
    await holdSaves?.future;
    return super.save(item);
  }
}

const _anchor = AnchorResult(
  points: [
    AnchorPoint(0.1, 0.2),
    AnchorPoint(0.9, 0.2),
    AnchorPoint(0.9, 0.8),
    AnchorPoint(0.1, 0.8),
    AnchorPoint(0.5, 0.2),
    AnchorPoint(0.5, 0.8),
  ],
  leftToMidDistanceM: 10,
  midToRightDistanceM: 10,
  runwayWidthM: 1.22,
);

final _video = UploadVideoFile(bytes: Uint8List.fromList([1, 2, 3]), filename: 'a.mp4', mimeType: 'video/mp4');

RecordingSnapshot _snapshot({
  String session = 'S1',
  int camera = 1,
  String runningDirection = RunningDirection.auto,
}) => RecordingSnapshot(
  runSessionId: session,
  runnerId: 'runner-1',
  recordedAt: DateTime(2026, 12, 7, 15, 30),
  cameraIndex: camera,
  cameraCount: 2,
  fps: 60,
  note: 'trial 1',
  isLongJump: true,
  runningDirection: runningDirection,
  anchors: _anchor,
);

String _message(String type, Map<String, dynamic> data) => jsonEncode({'type': type, 'data': data});

void main() {
  late _QueueBackend backend;
  late InMemoryUploadQueueStore store;

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_TestAuthNotifier.new),
        backendProvider.overrideWithValue(backend),
        uploadQueueStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(c.dispose);
    c.listen(recordControllerProvider, (_, _) {});
    return c;
  }

  setUp(() {
    backend = _QueueBackend();
    store = InMemoryUploadQueueStore();
  });

  test('in slow-network mode a stop frees the room and snapshots the recording for the queue', () {
    final c = container();
    final controller = c.read(recordControllerProvider.notifier);
    controller.toggleMasterRecording(true, 1);
    controller.setAnchor(_anchor);
    controller.receive(
      _message('roomStatus', {'roomId': 'R', 'expectedCameraCount': 2, 'slowNetworkMode': true, 'members': []}),
    );
    controller.receive(
      _message('startRecording', {
        'runnerId': 'runner-1',
        'fps': 60,
        'note': 'trial 1',
        'isLongJump': true,
        'recordingSessionId': 'S1',
      }),
    );
    controller.receive(_message('stopRecording', {'slowNetworkMode': true, 'pauseAutoUpload': false}));

    final state = c.read(recordControllerProvider);
    expect(state.status, RecordStatus.ready);
    expect(state.queuedStopCount, 1);
    expect(state.stoppedTakeIncomplete, isFalse); // every camera has it: no copy in Photos
    final snap = state.stoppedRecording!;
    expect((snap.runSessionId, snap.runnerId, snap.cameraIndex, snap.cameraCount), ('S1', 'runner-1', 1, 2));
    expect((snap.isLongJump, snap.note, snap.anchors?.runwayWidthM), (true, 'trial 1', 1.22));
  });

  test('without slow-network mode a stop still waits for the uploads', () {
    final c = container();
    final controller = c.read(recordControllerProvider.notifier);
    controller.receive(_message('roomStatus', {'roomId': 'R', 'expectedCameraCount': 1, 'members': []}));
    controller.receive(_message('startRecording', {'runnerId': 'runner-1', 'recordingSessionId': 'S1'}));
    controller.receive(_message('stopRecording', {}));

    expect(c.read(recordControllerProvider).status, RecordStatus.uploading);
    expect(c.read(recordControllerProvider).queuedStopCount, 0);
  });

  test('a queued video uploads into the pre-assigned session with its long-jump settings', () async {
    final c = container();
    await c.read(recordControllerProvider.notifier).queueRecording(_video, _snapshot());
    await pumpEventQueue();

    expect(backend.uploadedCameras, [1]);
    expect(backend.sessionCalls.single, {
      'runnerId': 'runner-1',
      'runSessionId': 'S1',
      'cameraIndex': 1,
      'cameraCount': 2,
      'isLongJump': true,
      'runningDirection': RunningDirection.auto,
      'runwayWidthM': 1.22,
      'date': DateTime(2026, 12, 7, 15, 30),
    });
    final done = c.read(recordControllerProvider).uploadQueue.single;
    expect(done.status, PendingUploadStatus.completed);
    // the server has the video: the phone no longer holds it, only how big it was
    expect(done.bytes, isNull);
    expect(done.path, isNull);
    expect(done.sizeInBytes, 3);
    expect(store.items, isEmpty);
  });

  test('a paused queue keeps videos on the device until the master triggers the upload', () async {
    final c = container();
    final controller = c.read(recordControllerProvider.notifier);
    controller.receive(
      _message('roomStatus', {'roomId': 'R', 'slowNetworkMode': true, 'pauseAutoUpload': true, 'members': []}),
    );
    await controller.queueRecording(_video, _snapshot());
    await pumpEventQueue();

    expect(backend.sessionCalls, isEmpty);
    expect(store.items, hasLength(1));
    expect(store.warnsBeforeLeaving, isTrue);

    controller.receive(_message('triggerQueueUpload', {}));
    await pumpEventQueue();

    expect(backend.sessionCalls, hasLength(1));
    expect(c.read(recordControllerProvider).pauseAutoUpload, isFalse);
    expect(store.items, isEmpty);
    expect(store.warnsBeforeLeaving, isFalse);
  });

  test('a failed upload stays in the queue and on the device until a retry succeeds', () async {
    final c = container();
    final controller = c.read(recordControllerProvider.notifier);
    backend.failUploads = true;

    final uploaded = await controller.queueRecording(_video, _snapshot(), uploadNow: true);

    expect(uploaded, isFalse);
    final failed = c.read(recordControllerProvider).uploadQueue.single;
    expect(failed.status, PendingUploadStatus.failed);
    expect(failed.error, contains('network down'));
    expect(store.items[failed.id]?.status, PendingUploadStatus.failed);

    backend.failUploads = false;
    controller.uploadAllQueued();
    await pumpEventQueue();

    expect(backend.sessionCalls, hasLength(1));
    expect(store.items, isEmpty);
  });

  test('videos left on the device are restored and uploaded when the page opens again', () async {
    final interrupted = PendingVideoUpload(
      id: 'left-over',
      snapshot: _snapshot(session: 'S0', camera: 0),
      bytes: Uint8List.fromList([9]),
      filename: 'old.mp4',
      mimeType: 'video/mp4',
      status: PendingUploadStatus.uploading,
    );
    final restored = PendingVideoUpload.fromMetaJson(
      jsonDecode(jsonEncode(interrupted.toMetaJson())) as Map<String, dynamic>,
      bytes: interrupted.bytes,
    );
    expect(restored.status, PendingUploadStatus.queued);
    expect(restored.snapshot.anchors?.points, hasLength(6));
    await store.save(restored);

    container();
    await pumpEventQueue();

    expect(backend.sessionCalls.single['runSessionId'], 'S0');
    expect(store.items, isEmpty);
  });

  test('a queued video keeps the host 跑步方向; one queued before the field existed is auto', () async {
    final snapshot = _snapshot(runningDirection: RunningDirection.rightToLeft);
    final restored = RecordingSnapshot.fromJson(
      jsonDecode(jsonEncode(snapshot.toJson())) as Map<String, dynamic>,
    );
    expect(restored.runningDirection, RunningDirection.rightToLeft);
    final legacy = Map<String, dynamic>.from(snapshot.toJson())..remove('runningDirection');
    expect(RecordingSnapshot.fromJson(legacy).runningDirection, RunningDirection.auto);

    final c = container();
    await c.read(recordControllerProvider.notifier).queueRecording(_video, snapshot);
    await pumpEventQueue();
    expect(backend.sessionCalls.single['runningDirection'], RunningDirection.rightToLeft);
  });

  test('leaving the room keeps the queue', () async {
    final c = container();
    final controller = c.read(recordControllerProvider.notifier);
    controller.receive(_message('roomStatus', {'roomId': 'R', 'pauseAutoUpload': true, 'members': []}));
    await controller.queueRecording(_video, _snapshot());

    controller.leaveRoom();

    expect(c.read(recordControllerProvider).roomId, isNull);
    expect(c.read(recordControllerProvider).uploadQueue, hasLength(1));
  });

  test('members report how many videos each device still has to upload', () {
    final c = container();
    c.read(recordControllerProvider.notifier).receive(
      _message('roomStatus', {
        'roomId': 'R',
        'members': [
          {'id': 'a', 'cameraIndex': 0, 'pendingUploadCount': 2, 'isUploading': true},
        ],
      }),
    );

    final member = c.read(recordControllerProvider).members.single;
    expect((member.pendingUploadCount, member.isUploading), (2, true));
  });
  test('a video uploaded right after its stop is not also picked up by the queue worker', () async {
    final slowStore = _SlowSaveStore();
    store = slowStore;
    final c = container();
    final controller = c.read(recordControllerProvider.notifier);
    backend.holdUploads = Completer<void>();
    await controller.queueRecording(_video, _snapshot(session: 'S0', camera: 0));
    await pumpEventQueue();

    slowStore.holdSaves = Completer<void>();
    final uploadNow = controller.queueRecording(_video, _snapshot(), uploadNow: true);
    await pumpEventQueue();
    final firstUpload = backend.holdUploads!;
    backend.holdUploads = Completer<void>();
    firstUpload.complete();
    await pumpEventQueue();
    slowStore.holdSaves!.complete();
    await pumpEventQueue();
    backend.holdUploads!.complete();

    expect(await uploadNow, isTrue);
    await pumpEventQueue();
    expect(backend.sessionCalls.map((call) => call['runSessionId']), ['S0', 'S1']);
  });
  group('the backup download is named after the runner, camera and time', () {
    PendingVideoUpload video(String filename, String mimeType) => PendingVideoUpload(
      id: 'x',
      snapshot: _snapshot(camera: 1),
      bytes: Uint8List.fromList([1]),
      filename: filename,
      mimeType: mimeType,
    );

    test('keeps the recording\'s own video extension', () {
      expect(video('REC_8F3A.mp4', 'video/mp4').backupFilename('王小明'), '王小明_cam2_20261207-153000.mp4');
      expect(video('clip.MOV', 'video/quicktime').backupFilename('Amy'), 'Amy_cam2_20261207-153000.mov');
    });

    test('takes the extension from the video type when the name has none', () {
      expect(video('blob', 'video/webm').backupFilename('Amy'), 'Amy_cam2_20261207-153000.webm');
    });

    test('replaces characters that are not allowed in file names', () {
      expect(video('a.mp4', 'video/mp4').backupFilename(' A/B: C? '), 'A_B_C_cam2_20261207-153000.mp4');
      expect(video('a.mp4', 'video/mp4').backupFilename(''), 'runner_cam2_20261207-153000.mp4');
    });
  });
}
