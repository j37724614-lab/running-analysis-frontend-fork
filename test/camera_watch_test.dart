import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/camera_snapshot/camera_snapshot_nonweb.dart';
import 'package:frontend/feature/record/level/camera_level_model.dart';
import 'package:frontend/feature/record/level/level_shift_monitor.dart';
import 'package:frontend/feature/record/widget/camera_preview_grid.dart';

import 'helpers/fake_record_channel.dart';

CameraLevelData _level(double roll, [double pitch = 0]) =>
    CameraLevelData(roll: roll, pitch: pitch, isAvailable: true);

void main() {
  group('a knocked or moved camera', () {
    final t0 = DateTime(2026, 12, 8, 10);
    DateTime at(int seconds) => t0.add(Duration(seconds: seconds));

    test('while recording: alerts once when it tilts 5 degrees from where the take started', () {
      final monitor = LevelShiftMonitor()..startRecording(_level(0));
      expect(monitor.update(_level(4.9), at(1)), isNull);
      expect(monitor.update(_level(6), at(2)), 6);
      expect(monitor.update(_level(7), at(3)), isNull);
      expect(monitor.update(_level(0, -5.5), at(4)), isNull, reason: 'still the same knock');
    });

    test('while recording: alerts again after it was put back', () {
      final monitor = LevelShiftMonitor()..startRecording(_level(0));
      expect(monitor.update(_level(6), at(1)), 6);
      expect(monitor.update(_level(4.5), at(2)), isNull);
      expect(monitor.update(_level(6), at(3)), isNull, reason: 'hovering near the threshold');
      expect(monitor.update(_level(3.9), at(4)), isNull);
      expect(monitor.update(_level(6), at(5)), 6);
    });

    test('while recording: no level at the start means nothing to compare with', () {
      final monitor = LevelShiftMonitor()..startRecording(null);
      expect(monitor.update(_level(20), at(1)), isNull);
    });

    test('between takes: alerts once it stands still at a new angle, then that angle counts', () {
      final monitor = LevelShiftMonitor();
      expect(monitor.update(_level(0), at(0)), isNull);
      expect(monitor.update(_level(0.5), at(3)), isNull); // stood still 3 s: this is where it is
      expect(monitor.update(_level(8), at(4)), isNull); // moving
      expect(monitor.update(_level(8.5), at(6)), isNull);
      expect(monitor.update(_level(8.2), at(7)), closeTo(7.7, 1e-9)); // stood 3 s at a new angle
      expect(monitor.update(_level(8.3), at(20)), isNull);
    });

    test('a take starting and stopping resets where the camera stands', () {
      final monitor = LevelShiftMonitor()..startRecording(_level(0));
      monitor.stopRecording();
      expect(monitor.update(_level(10), at(0)), isNull);
      expect(monitor.update(_level(10), at(3)), isNull); // the angle it stands at after the take
      expect(monitor.update(_level(10.5), at(10)), isNull);
    });
  });

  group('a camera preview for the host', () {
    test('is scaled so its longest side is 640 pixels', () {
      expect(snapshotPixelRatio(const Size(1280, 720)), 0.5);
      expect(snapshotPixelRatio(const Size(360, 640)), 1);
    });

    test('is a JPEG', () {
      final frame = RgbaFrame(width: 4, height: 2, pixels: Uint8List(4 * 2 * 4));
      final jpeg = base64Decode(encodeRgbaAsBase64Jpeg(frame));
      expect(jpeg.sublist(0, 2), [0xFF, 0xD8]);
    });
  });

  group('the room', () {
    test('a camera sends its preview with its level, and an alert when it was moved', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);

        h.controller.sendCameraPreview('img', level: _level(1.25, -2.5));
        async.flushMicrotasks();

        expect(h.channel.sentData('cameraPreview').single, {
          'image': 'img',
          'levelRoll': 1.25,
          'levelPitch': -2.5,
        });
        h.container.dispose();
      });
    });

    test('a camera without level sensors sends its preview alone', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        h.controller.sendCameraPreview('img', level: const CameraLevelData());
        async.flushMicrotasks();
        expect(h.channel.sentData('cameraPreview').single, {'image': 'img'});
        h.container.dispose();
      });
    });

    test('a camera moved between takes alerts nobody: it is being set up', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        h.controller.sendLevelAlert(7);
        async.flushMicrotasks();
        expect(h.channel.sentData('levelAlert'), isEmpty);
        h.container.dispose();
      });
    });

    test('a camera moved during a take alerts the room', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        h.channel.fromServer('startRecording', {'recordingSessionId': 's1'});
        async.flushMicrotasks();
        h.controller.sendLevelAlert(6.04);
        async.flushMicrotasks();
        expect(h.channel.sentData('levelAlert').single, {'driftDegrees': 6.0, 'isRecording': true});
        h.container.dispose();
      });
    });

    test('a camera sitting out a take does not alert', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.joinRoom('123', 1);
        async.flushMicrotasks();
        h.roomStatus(
          extra: {
            'recordingStatus': 'recording',
            'recording': {'recordingSessionId': 's1'},
          },
        );
        async.flushMicrotasks();
        expect(h.state.sittingOutTake, isTrue);
        h.controller.sendLevelAlert(7);
        async.flushMicrotasks();
        expect(h.channel.sentData('levelAlert'), isEmpty);
        h.container.dispose();
      });
    });

    test('the host ignores an alert an older App sends between takes', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        h.channel.fromServer('levelAlert', {
          'cameraIndex': 1,
          'driftDegrees': 6.2,
          'isRecording': false,
        });
        h.channel.fromServer('levelAlert', {'cameraIndex': 1, 'driftDegrees': 6.2});
        async.flushMicrotasks();
        expect(h.state.levelAlert, isNull);
        expect(h.state.cameraLevelShifts, isEmpty);
        h.container.dispose();
      });
    });

    test('the host keeps the latest preview of each camera', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        final image = base64Encode([1, 2, 3]);
        h.channel.fromServer('cameraPreview', {
          'image': image,
          'cameraIndex': 1,
          'levelRoll': 1.5,
          'levelPitch': -2,
        });
        h.channel.fromServer('cameraPreview', {'image': '', 'cameraIndex': 0});
        async.flushMicrotasks();

        final frame = h.state.cameraPreviews[1]!;
        expect(frame.jpeg, [1, 2, 3]);
        expect((frame.roll, frame.pitch), (1.5, -2.0));
        expect(h.state.cameraPreviews.containsKey(0), isFalse);
        h.container.dispose();
      });
    });

    test('the host is alerted and marks the camera until the next take', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.hostRoom(async);
        h.channel.fromServer('levelAlert', {
          'memberId': 'cam',
          'cameraIndex': 1,
          'driftDegrees': 6.2,
          'isRecording': true,
        });
        async.flushMicrotasks();
        expect(h.state.levelAlert?.cameraIndex, 1);
        expect(h.state.levelAlert?.driftDegrees, 6.2);
        expect(h.state.levelAlert?.isRecording, isTrue);
        expect(h.state.cameraLevelShifts, {1: 6.2});

        h.channel.fromServer('startRecording', {'recordingSessionId': 's2'});
        async.flushMicrotasks();
        expect(h.state.cameraLevelShifts, isEmpty);
        h.container.dispose();
      });
    });
  });

  testWidgets('the host sees a tile per camera with its preview, level and a moved mark', (
    tester,
  ) async {
    final h = RecordHarness();
    h.controller.createRoom(2);
    await tester.pump();
    h.roomStatus(myId: 'host-1', iAmMaster: true);
    await tester.pump();
    h.channel.fromServer('cameraPreview', {
      'image': base64Encode(_onePixelPng),
      'cameraIndex': 0,
      'levelRoll': -1.5,
      'levelPitch': 2.3,
    });
    h.channel.fromServer('levelAlert', {
      'cameraIndex': 1,
      'driftDegrees': 6.2,
      'isRecording': true,
    });
    await tester.pump();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: const MaterialApp(home: Scaffold(body: CameraPreviewGrid())),
      ),
    );

    expect(find.text('相機 1'), findsOneWidget);
    expect(find.text('相機 2'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('還沒有畫面'), findsOneWidget);
    expect(find.textContaining('左右 1.5° · 前後 2.3°'), findsOneWidget);
    expect(find.textContaining('被移動 6.2°'), findsOneWidget);
    h.container.dispose();
  });
}

final _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);
