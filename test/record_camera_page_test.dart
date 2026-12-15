// What the recording page's camera shows and does, small in the room page and full screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

import 'helpers/record_camera_page.dart';

void main() {
  void testPage(
    String description,
    Future<void> Function(RecordCameraPage page) body, {
    Size size = const Size(1200, 700),
  }) {
    testWidgets(description, (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final page = RecordCameraPage(tester);
      await body(page);
      await page.close();
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  Future<void> pressStart(RecordCameraPage page) => page.tap(find.text(page.l10n.startRecording));
  int started(RecordCameraPage page) =>
      page.room.channels.isEmpty ? 0 : page.room.channel.sentData('startRecording').length;

  group('the host presses start in full screen', () {
    testPage('a ready room starts the take', (page) async {
      await page.open(readyHost());
      await page.enterFullScreen();
      await pressStart(page);
      expect(started(page), 1);
    });

    final problems =
        <String, (RecordState Function(RecordState), String Function(RecordCameraPage))>{
          'two phones at the same camera': (
            (s) => s.copyWith(
              members: [
                ...s.members,
                RecordMember(id: 'x', cameraIndex: 1, isReady: true),
              ],
            ),
            (page) => page.l10n.duplicateCameraPositionError('${page.l10n.camera} 2'),
          ),
          'a camera not connected': (
            (s) => s.copyWith(members: [s.members.first]),
            (page) => page.l10n.camerasNotAllConnected(1, 2),
          ),
          'another camera not ready': (
            (s) => s.copyWith(
              members: [
                s.members.first,
                RecordMember(id: 'cam', cameraIndex: 1),
              ],
            ),
            (page) => page.l10n.slavesNotReadyWarning('${page.l10n.camera} 2'),
          ),
          'its own anchors missing': (
            (s) => s.copyWith(clearAnchor: true),
            (page) => page.l10n.pleaseSetAnchorFullscreen,
          ),
          'the server has not heard yet that it is ready': (
            (s) => s.copyWith(
              members: [
                RecordMember(id: 'host', cameraIndex: 0, isMaster: true),
                s.members.last,
              ],
            ),
            (page) => page.l10n.pleaseSetAnchorFullscreen,
          ),
          'held upright, without anchors, another camera not ready': (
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
          ),
        };
    problems.forEach((name, problem) {
      testPage('$name: says so and does not start', (page) async {
        await page.open(problem.$1(readyHost()));
        await page.enterFullScreen();
        await pressStart(page);
        expect(find.text(problem.$2(page)), findsOneWidget);
        expect(started(page), 0);
      });
    });

    testPage('no runner chosen: says so and does not start', (page) async {
      final host = readyHost();
      await page.open(
        RecordState(
          role: host.role,
          status: host.status,
          roomId: host.roomId,
          expectedCameraCount: 2,
          members: host.members,
        ),
      );
      await page.enterFullScreen();
      await pressStart(page);
      expect(find.text(page.l10n.pleaseSelectRunnerToRecord), findsOneWidget);
      expect(started(page), 0);
    });
  });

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
