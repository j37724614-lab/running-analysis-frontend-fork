// What the recording page's camera shows and does, small in the room page and full screen.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/widget/record_camera_view.dart';
import 'package:frontend/utils/upload_stall_guard.dart';

import 'helpers/record_camera_page.dart';

/// A server that takes the video only when the test says so; never, as over a stalled network.
class _HeldUploads extends FakeBackendRepo {
  final arrived = Completer<String>();
  var asked = false;

  @override
  Future<String> uploadVideo(int index, UploadVideoFile file) {
    asked = true;
    return arrived.future;
  }
}

/// copyWith cannot clear the runner.
RecordState _withoutRunner(RecordState host) => RecordState(
  role: host.role,
  status: host.status,
  roomId: host.roomId,
  expectedCameraCount: host.expectedCameraCount,
  isRecordingEnabled: host.isRecordingEnabled,
  myCameraIndex: host.myCameraIndex,
  isPhysicallyReady: host.isPhysicallyReady,
  anchorResult: host.anchorResult,
  members: host.members,
);

/// The same room with no anchors yet (copyWith cannot clear them).
RecordState _withoutAnchors(RecordState host) => RecordState(
  role: host.role,
  status: host.status,
  roomId: host.roomId,
  expectedCameraCount: host.expectedCameraCount,
  isRecordingEnabled: host.isRecordingEnabled,
  myCameraIndex: host.myCameraIndex,
  isPhysicallyReady: host.isPhysicallyReady,
  runnerId: host.runnerId,
  members: host.members,
  isLongJump: host.isLongJump,
);

void main() {
  void testPage(
    String description,
    Future<void> Function(RecordCameraPage page) body, {
    Size size = const Size(1200, 700),
    bool showsRoom = false,
    BackendInterface Function()? backend,
  }) {
    testWidgets(description, (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final page = RecordCameraPage(tester, showsRoom: showsRoom, backend: backend?.call());
      try {
        await body(page);
      } finally {
        await page.close(); // a notice left open would hide those of the next test
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  // Before any anchor is set, the pit camera keeps saying whether the white board is in view (the
  // fake camera shows no board); it knows the room is long jump from the room's status.
  testPage('the pit camera says whether it sees the white board before its anchors', (page) async {
    await page.open(
      _withoutAnchors(
        readyHost().copyWith(role: RecordRole.slave, myCameraIndex: 1, isLongJump: true),
      ),
    );
    expect(find.text('正在找踏板'), findsOneWidget);
    final notInView = find.text('看不到白色踏板，請讓踏板入鏡');
    for (var i = 0; i < 5 && notInView.evaluate().isEmpty; i++) {
      await page.tester.pump(const Duration(seconds: 3)); // the live check's interval
      await page.letCameraWork();
    }
    expect(notInView, findsOneWidget);
  });

  // Only the pit camera looks for the board: the host filming the runway says nothing about it.
  testPage('the host on the runway does not look for the white board', (page) async {
    await page.open(_withoutAnchors(readyHost().copyWith(isLongJump: true)));
    for (var i = 0; i < 2; i++) {
      await page.tester.pump(const Duration(seconds: 3)); // the live check's interval
      await page.letCameraWork();
    }
    expect(find.textContaining('踏板'), findsNothing);
  });

  int started(RecordCameraPage page) =>
      page.room.channels.isEmpty ? 0 : page.room.channel.sentData('startRecording').length;

  // The host can start a take in the room page and in full screen, with the same checks.
  for (final inFullScreen in [false, true]) {
    void testStart(
      String description,
      RecordState Function(RecordState) change,
      String Function(RecordCameraPage page)? problem, {
      Size size = const Size(1200, 700),
    }) {
      final where = inFullScreen ? 'full screen' : 'room page';
      testPage(
        '$where, start pressed: $description',
        (page) async {
          await page.open(change(readyHost()));
          if (inFullScreen) await page.enterFullScreen();
          final button = find.text(
            inFullScreen ? page.l10n.startRecording : page.l10n.startSyncRecording,
          );
          await page.tester.ensureVisible(button);
          await page.tap(button);
          if (problem == null) {
            expect(started(page), 1);
          } else {
            expect(find.text(problem(page)), findsOneWidget);
            expect(started(page), 0);
          }
        },
        size: size,
        showsRoom: !inFullScreen,
      );
    }

    testStart('a ready room starts the take', (s) => s, null);
    testStart('no runner chosen', (s) => _withoutRunner(s), (page) {
      return inFullScreen ? page.l10n.pleaseSelectRunnerToRecord : page.l10n.selectRunnerRequired;
    });
    testStart(
      'two phones at the same camera',
      (s) => s.copyWith(
        members: [
          ...s.members,
          RecordMember(id: 'x', cameraIndex: 1, isReady: true),
        ],
      ),
      (page) => page.l10n.duplicateCameraPositionError('${page.l10n.camera} 2'),
    );
    testStart('a camera not connected', (s) => s.copyWith(members: [s.members.first]), (page) {
      return inFullScreen
          ? page.l10n.camerasNotAllConnected(1, 2)
          : '${page.l10n.cameraNotAssigned} (1/2)';
    });
    testStart(
      'another camera not ready',
      (s) => s.copyWith(
        members: [
          s.members.first,
          RecordMember(id: 'cam', cameraIndex: 1),
        ],
      ),
      (page) => page.l10n.slavesNotReadyWarning('${page.l10n.camera} 2'),
    );
    testStart(
      'held upright, without anchors, another camera not ready',
      (s) => s.copyWith(
        clearAnchor: true,
        isPhysicallyReady: false,
        members: [
          s.members.first,
          RecordMember(id: 'cam', cameraIndex: 1),
        ],
      ),
      (page) =>
          '${page.l10n.orientationLandscapeRequired}\n${page.l10n.pleaseSetAnchorFullscreen}\n'
          '${page.l10n.slavesNotReadyWarning('${page.l10n.camera} 2')}',
      // the room page looks at the screen itself to see how the phone is held
      size: inFullScreen ? const Size(1200, 700) : const Size(500, 900),
    );
    testStart(
      'the server has not heard yet that this phone is ready',
      (s) => s.copyWith(
        members: [
          RecordMember(id: 'host', cameraIndex: 0, isMaster: true),
          s.members.last,
        ],
      ),
      (page) => page.l10n.pleaseSetAnchorFullscreen,
    );
  }

  testPage('only the host has the start button, and only in full screen', (page) async {
    await page.open(readyHost());
    expect(find.text(page.l10n.startRecording), findsNothing);
    await page.enterFullScreen();
    expect(find.text(page.l10n.startRecording), findsOneWidget);
    await page.change((s) => s.copyWith(role: RecordRole.slave));
    expect(find.text(page.l10n.startRecording), findsNothing);
  });

  testPage('0.5x opens the ultra-wide lens, 2x zooms the main lens', (page) async {
    await page.open(readyHost());
    expect(page.camera.openedLenses, ['back']);
    await page.tap(find.text('0.5x'));
    expect(page.camera.openedLenses, ['back', 'back ultra wide']);
    expect(page.state.cameraZoom, 0.5);
    expect(page.state.anchorResult, isNull); // the anchors do not fit the new frame
    await page.tap(find.text('2.0x'));
    expect(page.camera.openedLenses.last, 'back');
    expect(page.camera.zoomLevels.last, 2);
  });

  testPage('no zooming during a take', (page) async {
    await page.open(readyHost());
    await page.enterFullScreen();
    expect(find.byType(Slider), findsOneWidget);
    await page.change((s) => s.copyWith(status: RecordStatus.recording));
    await page.letCameraWork();
    expect(page.camera.isRecording, isTrue);
    expect(find.byType(Slider), findsNothing);
    expect(find.text('0.5x'), findsNothing);
    expect(find.text(page.l10n.stopRecording), findsOneWidget);
  });

  testPage('counts down to the common start time', (page) async {
    await page.open(readyHost());
    page.room.controller.receive(
      '{"type":"startRecording","data":{"scheduledStartTime":'
      '"${DateTime.now().toUtc().add(const Duration(seconds: 60)).toIso8601String()}"}}',
    );
    await page.settle();
    expect(find.textContaining('秒後開始錄影'), findsOneWidget);
    expect(page.camera.isRecording, isFalse);
  });

  testPage('the level and Photos buttons show at once what they were set to', (page) async {
    Color? colorOf(IconData icon) {
      final button = page.tester.widget<Container>(
        find.ancestor(of: find.byIcon(icon), matching: find.byType(Container)).first,
      );
      return (button.decoration! as BoxDecoration).color;
    }

    await page.open(readyHost());
    await page.enterFullScreen();
    final on = colorOf(Icons.screen_rotation_alt);
    await page.tap(find.byIcon(Icons.screen_rotation_alt));
    expect(colorOf(Icons.screen_rotation_alt), Colors.black54);
    await page.tap(find.byIcon(Icons.photo_library_outlined));
    expect(colorOf(Icons.photo_library), on);
  });

  /// The take is filmed and stopped; this camera's video is on its way to the server.
  Future<void> filmAndStop(RecordCameraPage page) async {
    await page.change((s) => s.copyWith(status: RecordStatus.recording));
    await page.letCameraWork();
    await page.stopTake();
    expect(page.state.status, RecordStatus.uploading);
  }

  /// Lets the video's upload end: the phone's queue files take real time, and the take's details
  /// follow the video a second later.
  Future<void> letUploadEnd(RecordCameraPage page) async {
    for (var i = 0; i < 10; i++) {
      await page.letCameraWork();
      await page.tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// The server, once the phone has started sending it the video.
  Future<_HeldUploads> server(RecordCameraPage page) async {
    final server = page.backend as _HeldUploads;
    for (var i = 0; i < 10 && !server.asked; i++) {
      await page.letCameraWork(); // the phone's queue files take real time
    }
    expect(server.asked, isTrue);
    return server;
  }

  // At the track a stalled network kept a video uploading, with no way out of full screen.
  testPage('full screen can be left while a video is still uploading', (page) async {
    await page.open(readyHost());
    await page.enterFullScreen();
    await filmAndStop(page);
    expect(find.text(page.l10n.autoUploading), findsOneWidget);

    // the cover keeps a new take from starting meanwhile
    expect(find.text(page.l10n.startRecording).hitTestable(), findsNothing);
    await page.tap(find.byIcon(Icons.fullscreen_exit));
    expect(find.byIcon(Icons.fullscreen_exit), findsNothing);
  }, backend: _HeldUploads.new);

  testPage('a video given up says why, and waits in the upload queue', (page) async {
    await page.open(readyHost());
    await filmAndStop(page);

    (await server(page)).arrived.completeError(const UploadStalled(uploadStallTimeout));
    await letUploadEnd(page);
    expect(find.text(page.l10n.autoUploading), findsNothing);
    expect(page.state.status, RecordStatus.ready);
    expect(page.state.error, contains('上傳超過 60 秒沒有進度'));
    expect(page.state.uploadQueue.single.status, PendingUploadStatus.failed);
  }, backend: _HeldUploads.new);

  // Leaving the room before the video's upload ended must not bring the room back when it does.
  for (final getsThrough in [true, false]) {
    testPage(
      'a video that ${getsThrough ? 'gets through' : 'fails'} after the room was left leaves the '
      'phone out of it',
      (page) async {
        await page.open(readyHost());
        await filmAndStop(page);
        page.room.controller.leaveRoom();
        await page.settle();
        expect(find.byType(RecordCameraView), findsNothing);

        if (getsThrough) {
          (await server(page)).arrived.complete('temp-video');
        } else {
          (await server(page)).arrived.completeError(const UploadStalled(uploadStallTimeout));
        }
        await letUploadEnd(page);
        expect(page.state.status, RecordStatus.idle);
        expect(page.state.error, isNull);
        expect(
          page.state.uploadQueue.single.status,
          getsThrough ? PendingUploadStatus.completed : PendingUploadStatus.failed,
        );
      },
      showsRoom: true,
      backend: _HeldUploads.new,
    );
  }

  testPage('leaving the room closes full screen', (page) async {
    await page.open(readyHost());
    await page.enterFullScreen();
    expect(find.byIcon(Icons.fullscreen_exit), findsOneWidget);
    await page.change((s) => s.copyWith(clearRoomId: true, status: RecordStatus.idle));
    expect(find.byIcon(Icons.fullscreen_exit), findsNothing);
    expect(find.byIcon(Icons.fullscreen), findsOneWidget);
  });

  testPage('asks to turn a phone held upright', (page) async {
    await page.open(readyHost());
    expect(find.text(page.l10n.pleaseHoldDeviceHorizontally), findsOneWidget);
  }, size: const Size(500, 900));
}
