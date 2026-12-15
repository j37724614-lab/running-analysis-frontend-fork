// ignore_for_file: depend_on_referenced_packages, invalid_use_of_protected_member
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/widget/record_camera_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:toastification/toastification.dart';

import 'anchor_screens.dart' show kTestPicture;
import 'fake_camera.dart';
import 'fake_phone_plugins.dart';
import 'fake_record_channel.dart';

const kTestAnchors = AnchorResult(
  points: [
    AnchorPoint(0.2, 0.3),
    AnchorPoint(0.8, 0.3),
    AnchorPoint(0.9, 0.7),
    AnchorPoint(0.1, 0.7),
    AnchorPoint(0.5, 0.3),
    AnchorPoint(0.5, 0.7),
  ],
  leftToMidDistanceM: 4,
  midToRightDistanceM: 5,
  runwayWidthM: 1.2,
);

/// A room with two cameras, of which this phone is the host and camera 1, ready to record.
RecordState readyHost() => RecordState(
  role: RecordRole.master,
  status: RecordStatus.ready,
  roomId: '123',
  expectedCameraCount: 2,
  isRecordingEnabled: true,
  myCameraIndex: 0,
  isPhysicallyReady: true,
  anchorResult: kTestAnchors,
  runnerId: 'r1',
  members: [
    RecordMember(id: 'host', cameraIndex: 0, isReady: true, isMaster: true),
    RecordMember(id: 'cam', cameraIndex: 1, isReady: true),
  ],
);

/// The recording page's camera on a fake phone, in a room whose state the test sets.
class RecordCameraPage {
  RecordCameraPage(this.tester, {FakeCamera? camera})
    : camera = camera ?? FakeCamera(kTestPicture, maxZoom: 5, hasUltraWide: true);

  final WidgetTester tester;
  final FakeCamera camera;
  late final RecordHarness room;
  late AppLocalizations l10n;

  RecordState get state => room.state;
  set state(RecordState state) => room.controller.state = state;

  Future<void> open(RecordState initial) async {
    CameraPlatform.instance = camera;
    fakePhonePlugins(tester);
    room = RecordHarness();
    state = initial;
    l10n = await AppLocalizations.delegate.load(const Locale('zh'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: room.container,
        child: ToastificationWrapper(
          child: MaterialApp(
            locale: const Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: Center(child: RecordCameraView())),
          ),
        ),
      ),
    );
    await letCameraWork();
  }

  /// Opening a camera waits for real time, not for the test clock.
  Future<void> letCameraWork() async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await settle();
  }

  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> change(RecordState Function(RecordState state) change) async {
    state = change(state);
    await settle();
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await letCameraWork();
  }

  Future<void> enterFullScreen() => tap(find.byIcon(Icons.fullscreen));

  /// Closes the page and the room, and lets the timers and notices they left run out.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    room.container.dispose();
    await tester.pump(const Duration(seconds: 10));
  }
}
