import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/record/level/anchor_shift_watch.dart';
import 'package:frontend/feature/record/level/camera_level_model.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room_readiness.dart';
import 'package:frontend/feature/record/take_results/take_result.dart';

import 'helpers/fake_record_channel.dart';

CameraLevelData _level(double roll, [double pitch = 0]) =>
    CameraLevelData(roll: roll, pitch: pitch, isAvailable: true);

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

void main() {
  group('AnchorShiftWatch', () {
    final t0 = DateTime(2026, 12, 18, 10);
    DateTime at(int seconds) => t0.add(Duration(seconds: seconds));

    test('without anchors nothing counts', () {
      final watch = AnchorShiftWatch();
      expect(watch.update(_level(9), at(0)), isFalse);
      expect(watch.update(_level(9), at(5)), isFalse);
      expect(watch.moved, isNull);
    });

    test('a camera standing still 5° or more off its anchors\' level has moved', () {
      final watch = AnchorShiftWatch()..anchorsSetAt(_level(0));
      // turned by hand: still moving
      expect(watch.update(_level(3), at(0)), isFalse);
      expect(watch.update(_level(6), at(1)), isFalse);
      // standing at about 6° (within 1°) from second 1: moved once that lasts 3 seconds
      expect(watch.update(_level(6.2), at(2)), isFalse);
      expect(watch.update(_level(6.2), at(3)), isFalse);
      expect(watch.update(_level(6.2), at(4)), isTrue);
      expect(watch.moved, closeTo(6.2, 1e-9));
    });

    test('back within 4° the move is over', () {
      final watch = AnchorShiftWatch()..anchorsSetAt(_level(0));
      watch.update(_level(0, 7), at(0));
      watch.update(_level(0, 7), at(3));
      expect(watch.moved, 7);
      expect(watch.update(_level(0, 3.5), at(4)), isTrue);
      expect(watch.moved, isNull);
    });

    test('anchors set (or confirmed) again start from the level then', () {
      final watch = AnchorShiftWatch()..anchorsSetAt(_level(0));
      watch.update(_level(8), at(0));
      watch.update(_level(8), at(3));
      expect(watch.moved, 8);
      watch.anchorsSetAt(_level(8));
      expect(watch.moved, isNull);
      expect(watch.update(_level(8.5), at(10)), isFalse);
    });
  });

  group('the room', () {
    test('the host learns which cameras moved since their anchors were set', () {
      final state = RecordState(
        expectedCameraCount: 2,
        members: [
          RecordMember(id: 'a', cameraIndex: 0, anchorShiftDegrees: 6.2),
          RecordMember(id: 'b', cameraIndex: 1),
        ],
      );
      expect(RoomReadiness(state).anchorMovedCameras, {0: 6.2});
      expect(RoomReadiness(state.copyWith(recordOnly: true)).anchorMovedCameras, isEmpty);
    });

    test('a member says how far it moved', () {
      final member = RecordMember.fromJson({'id': 'a', 'cameraIndex': 0, 'anchorShiftDegrees': 6});
      expect(member.anchorShiftDegrees, 6.0);
      expect(RecordMember.fromJson({'id': 'a'}).anchorShiftDegrees, isNull);
    });

    test('a take result says when a camera moved during the take', () {
      expect(
        CameraTakeResult.fromJson({
          'cameraIndex': 0,
          'state': 'uploaded',
          'levelMaxDrift': 6.2,
        }).movedDuringTake,
        isTrue,
      );
      expect(
        CameraTakeResult.fromJson({
          'cameraIndex': 0,
          'state': 'uploaded',
          'levelMaxDrift': 1.0,
        }).movedDuringTake,
        isFalse,
      );
    });
  });

  group('the camera', () {
    test('tells the room it moved, and that it is fine again', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        h.controller.reportAnchorMoved(6.04);
        async.flushMicrotasks();
        expect(h.state.anchorMovedDegrees, 6.04);
        expect(h.channel.sentData('anchorShift').last, {'driftDegrees': 6.0});

        h.controller.confirmAnchorsStillFit();
        async.flushMicrotasks();
        expect(h.state.anchorMovedDegrees, isNull);
        expect(h.state.anchorConfirmTick, 1);
        expect(h.channel.sentData('anchorShift').last, {'driftDegrees': null});
        h.container.dispose();
      });
    });

    test('setting the anchors again ends the move', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        h.controller.reportAnchorMoved(7);
        h.controller.setAnchor(_anchor);
        async.flushMicrotasks();
        expect(h.state.anchorMovedDegrees, isNull);
        expect(h.channel.sentData('anchorShift').last, {'driftDegrees': null});
        h.container.dispose();
      });
    });

    test('says it again after rejoining the room', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);
        h.controller.reportAnchorMoved(7);
        async.flushMicrotasks();
        h.channel.dropFromServer();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 1));
        h.roomStatus(myId: 'cam-again');
        async.flushMicrotasks();
        expect(h.channel.sentData('anchorShift').single, {'driftDegrees': 7.0});
        h.container.dispose();
      });
    });
  });
}
