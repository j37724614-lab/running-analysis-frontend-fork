// A take filmed on the recording page: its video goes to the server while it is filmed, and whole
// when that is not possible.
import 'dart:async';

// The interface is the camera plugin's own way to replace the hardware in a test.
// ignore: depend_on_referenced_packages
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/upload_seperately_request.dart';
import 'package:frontend/entities/upload_seperately_status.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/record/live_upload/recording_parts.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';

import 'helpers/anchor_screens.dart' show kTestPicture;
import 'helpers/fake_camera.dart';
import 'helpers/record_camera_page.dart';

/// Two parts, there once the camera films; the recording is over when it has stopped.
class _Parts implements RecordingParts {
  _Parts(this.isFilming, {this.failure});

  final bool Function() isFilming;
  final Object? failure;
  bool isDeleted = false;
  bool _hasBegun = false;

  @override
  Future<Uint8List?> read(int number) async {
    _hasBegun = _hasBegun || isFilming();
    return _hasBegun && number < 2 ? Uint8List(1) : null;
  }

  @override
  Future<int?> count() async =>
      isFilming() || !_hasBegun ? null : (failure == null ? 2 : throw failure!);

  @override
  Future<void> deletePart(int number) async {}

  @override
  Future<void> delete() async => isDeleted = true;
}

/// Notes the order in which a take is set up; its start call answers when the test says so.
class _Camera extends FakeCamera {
  _Camera(this.steps) : super(kTestPicture);

  final List<String> steps;
  final startAnswer = Completer<void>();
  bool canStop = true;
  XFile? video; // instead of the usual one
  Completer<void>? stopAnswer; // the stop call waits for it

  @override
  Future<void> prepareForVideoRecording() async => steps.add('camera prepared');

  @override
  Future<void> startVideoCapturing(VideoCaptureOptions options) async {
    steps.add('start');
    await startAnswer.future;
    await super.startVideoCapturing(options);
  }

  @override
  Future<XFile> stopVideoRecording(int cameraId) async {
    if (!canStop) throw Exception('no file');
    steps.add('stop');
    await stopAnswer?.future;
    final usual = await super.stopVideoRecording(cameraId);
    return video ?? usual;
  }

  @override
  Future<void> dispose(int cameraId) async => steps.add('camera closed');
}

class _Server extends FakeBackendRepo {
  final List<String> calls = [];

  @override
  Future<void> uploadVideoPart(
    String uploadId,
    int number,
    Uint8List part, {
    required void Function() onProgress,
    required Future<void> cancelled,
  }) async => calls.add('part $number');

  @override
  Future<String> finishVideoParts(
    String uploadId, {
    required int cameraIndex,
    required int partCount,
  }) async {
    calls.add('join $partCount');
    return '0000000a_cam1';
  }

  @override
  Future<String> uploadVideo(int index, UploadVideoFile file) async {
    calls.add('whole video');
    return '0000000b_cam1';
  }

  @override
  Future<UploadSeperatelyStatus> uploadSeperatelyNew(
    NewRunSession session,
    CameraVideo video,
  ) async {
    calls.add('take with ${video.tempVideoId}');
    return UploadSeperatelyStatus(
      runnerId: session.runnerId,
      runSessionId: session.id ?? 'new',
      unuploadedCameraIndexes: [1],
      isAllUploaded: false,
    );
  }
}

void main() {
  /// Films a take with [change] made to the room; [failure]: the phone could not write the parts.
  void testTake(
    String description, {
    RecordState Function(RecordState)? change,
    RecordState Function(RecordState)? changeWhileFilming,
    bool hasParts = true,
    Object? failure,
    required void Function(_Server server, List<_Parts> parts) whileFilming,
    required void Function(RecordCameraPage page, _Server server, List<_Parts> parts) afterwards,
  }) {
    testWidgets(description, (tester) async {
      tester.view.physicalSize = const Size(1200, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = _Server();
      final asked = <_Parts>[];
      late final RecordCameraPage page;
      page = RecordCameraPage(
        tester,
        backend: server,
        overrides: [
          prepareRecordingPartsProvider.overrideWithValue(() async {
            if (!hasParts) return null;
            asked.add(_Parts(() => page.camera.isRecording, failure: failure));
            return asked.last;
          }),
        ],
      );
      try {
        await page.open((change ?? (s) => s)(readyHost()));
        await page.change((s) => s.copyWith(status: RecordStatus.recording));
        await page.letCameraWork();
        expect(page.camera.isRecording, isTrue);
        whileFilming(server, asked);
        if (changeWhileFilming != null) await page.change(changeWhileFilming);
        await page.stopTake();
        for (var i = 0; i < 10; i++) {
          await page.letCameraWork(); // the phone's queue files take real time
          await tester.pump(const Duration(milliseconds: 500));
        }
        afterwards(page, server, asked);
      } finally {
        await page.close();
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }

  testTake(
    'the video is sent while it is filmed, and not a second time',
    whileFilming: (server, _) => expect(server.calls, ['part 0', 'part 1']),
    afterwards: (page, server, parts) {
      expect(server.calls, ['part 0', 'part 1', 'join 2', 'take with 0000000a_cam1']);
      expect(page.state.uploadQueue.single.status, PendingUploadStatus.completed);
      expect(parts.single.isDeleted, isTrue);
    },
  );

  testTake(
    'without parts the whole video is uploaded after the stop',
    hasParts: false,
    whileFilming: (server, _) => expect(server.calls, isEmpty),
    afterwards: (page, server, _) {
      expect(server.calls, ['whole video', 'take with 0000000b_cam1']);
      expect(page.state.uploadQueue.single.status, PendingUploadStatus.completed);
    },
  );

  testTake(
    'when the phone could not write the parts, the whole video is uploaded',
    failure: StateError('no'),
    whileFilming: (server, _) => expect(server.calls, ['part 0', 'part 1']),
    afterwards: (page, server, parts) {
      expect(server.calls.skip(2), ['whole video', 'take with 0000000b_cam1']);
      expect(parts.single.isDeleted, isTrue);
    },
  );

  testTake(
    'on a slow network nothing is sent while filming',
    change: (s) => s.copyWith(slowNetworkMode: true),
    whileFilming: (server, parts) {
      expect(parts, isEmpty);
      expect(server.calls, isEmpty);
    },
    afterwards: (_, server, _) => expect(server.calls, ['whole video', 'take with 0000000b_cam1']),
  );

  testTake(
    'a take that ends on a slow network waits in the queue with its whole video',
    changeWhileFilming: (s) => s.copyWith(slowNetworkMode: true),
    whileFilming: (server, _) => expect(server.calls, ['part 0', 'part 1']),
    afterwards: (_, server, parts) {
      expect(server.calls.skip(2), ['whole video', 'take with 0000000b_cam1']);
      expect(parts.single.isDeleted, isTrue);
    },
  );

  /// The page with a camera whose start call the test answers.
  Future<void> withSlowStart(
    WidgetTester tester,
    Future<void> Function(RecordCameraPage page, _Camera camera, _Parts parts, _Server server) body,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final camera = _Camera([]);
    final server = _Server();
    final parts = _Parts(() => camera.isRecording);
    final page = RecordCameraPage(
      tester,
      camera: camera,
      backend: server,
      overrides: [
        prepareRecordingPartsProvider.overrideWithValue(() async {
          camera.steps.add('parts asked for');
          return parts;
        }),
      ],
    );
    try {
      await page.open(readyHost());
      await page.change((s) => s.copyWith(status: RecordStatus.recording));
      await page.letCameraWork();
      await body(page, camera, parts, server);
    } finally {
      await page.close();
    }
  }

  testWidgets(
    'the parts are set up with the recording, ahead of its start',
    (tester) async {
      await withSlowStart(tester, (page, camera, _, _) async {
        expect(camera.steps, ['parts asked for', 'camera prepared', 'start']);
        camera.startAnswer.complete();
        await page.letCameraWork();
      });
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a take queued before its recording has begun is not uploaded live',
    (tester) async {
      await withSlowStart(tester, (page, camera, parts, server) async {
        await page.change((s) => s.copyWith(slowNetworkMode: true, pauseAutoUpload: true));
        await page.stopTake();
        camera.startAnswer.complete();
        for (var i = 0; i < 5; i++) {
          await page.letCameraWork();
        }
        expect(server.calls, isEmpty);
        expect(parts.isDeleted, isTrue);
        expect(page.state.uploadQueue.single.status, PendingUploadStatus.queued);
      });
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a recording that cannot start leaves no parts behind',
    (tester) async {
      await withSlowStart(tester, (page, camera, parts, server) async {
        camera.startAnswer.completeError(Exception('camera in use'));
        await page.letCameraWork();
        expect(parts.isDeleted, isTrue);
        await page.letCameraWork();
        expect(server.calls, isEmpty);
      });
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'leaving the room during a take ends its live upload',
    (tester) async {
      late _Parts left;
      await withSlowStart(tester, (page, camera, parts, _) async {
        camera.startAnswer.complete();
        await page.letCameraWork();
        expect(parts.isDeleted, isFalse);
        left = parts;
      });
      expect(left.isDeleted, isTrue);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a recording that cannot stop ends its live upload',
    (tester) async {
      await withSlowStart(tester, (page, camera, parts, server) async {
        camera.startAnswer.complete();
        await page.letCameraWork();
        camera.canStop = false;
        await page.stopTake();
        await page.letCameraWork();
        expect(server.calls, ['part 0', 'part 1']);
        expect(parts.isDeleted, isTrue);
      });
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  /// Leaves the page while the camera is still stopping, in a room changed by [change].
  Future<void> leaveWhileStopping(
    WidgetTester tester,
    RecordState Function(RecordState) change,
    void Function(RecordCameraPage page, _Camera camera, _Server server) afterwards, {
    XFile? video,
  }) => withSlowStart(tester, (page, camera, _, server) async {
    camera.startAnswer.complete();
    await page.letCameraWork();
    await page.change(change);
    camera.video = video;
    final stop = camera.stopAnswer = Completer<void>();
    await page.stopTake();
    camera.steps.clear();
    await tester.pumpWidget(const SizedBox());
    await page.letCameraWork();
    expect(camera.steps, isEmpty, reason: 'neither stopped twice nor closed too early');
    stop.complete();
    for (var i = 0; i < 10; i++) {
      await page.letCameraWork();
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(camera.steps, ['camera closed']);
    afterwards(page, camera, server);
  });

  testWidgets(
    'leaving while the camera stops still uploads the video',
    (tester) async {
      await leaveWhileStopping(tester, (s) => s, (page, _, server) {
        expect(page.state.uploadQueue.single.status, PendingUploadStatus.completed);
        expect(server.calls, ['part 0', 'part 1', 'join 2', 'take with 0000000a_cam1']);
      });
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'leaving while a queued take stops still queues the video',
    (tester) async {
      await leaveWhileStopping(
        tester,
        (s) => s.copyWith(slowNetworkMode: true, pauseAutoUpload: true),
        (page, _, _) => expect(page.state.uploadQueue.single.status, PendingUploadStatus.queued),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'leaving while the camera stops keeps a video the queue cannot take in Photos',
    (tester) async {
      const photos = MethodChannel('gal');
      final offered = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(photos, (call) async {
        if (call.method != 'putVideo') return true;
        offered.add((call.arguments as Map)['path']);
        throw PlatformException(code: 'ACCESS_DENIED'); // where it goes then is Photos' own test
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(photos, null),
      );
      await leaveWhileStopping(tester, (s) => s, video: XFile('/no/such/folder/take.mp4'), (
        page,
        _,
        _,
      ) {
        expect(page.state.uploadQueue, isEmpty);
        expect(offered, ['/no/such/folder/take.mp4']);
      });
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
