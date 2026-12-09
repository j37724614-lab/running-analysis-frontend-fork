import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/leave_room_warning.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';

const _anchor = AnchorResult(
  points: [
    AnchorPoint(0.10, 0.20),
    AnchorPoint(0.80, 0.20),
    AnchorPoint(0.80, 0.70),
    AnchorPoint(0.10, 0.70),
    AnchorPoint(0.45, 0.20),
    AnchorPoint(0.45, 0.70),
  ],
  leftToMidDistanceM: 10,
  midToRightDistanceM: 12,
  runwayWidthM: 1.22,
);

void main() {
  test('nothing to lose: no warning', () {
    expect(leaveRoomWarnings(RecordState(status: RecordStatus.ready, myCameraIndex: 1)), isEmpty);
  });

  test('a camera recording its part of the take is warned it loses it', () {
    final warnings = leaveRoomWarnings(
      RecordState(status: RecordStatus.recording, myCameraIndex: 1),
    );
    expect(warnings.single, contains('正在錄影'));
  });

  test('a camera sitting the take out, or a host without a camera, is not', () {
    expect(
      leaveRoomWarnings(
        RecordState(status: RecordStatus.recording, myCameraIndex: 1, sittingOutTake: true),
      ),
      isEmpty,
    );
    expect(leaveRoomWarnings(RecordState(status: RecordStatus.recording)), isEmpty);
  });

  test('a take still uploading and set anchors are each warned about', () {
    final warnings = leaveRoomWarnings(
      RecordState(status: RecordStatus.uploading, myCameraIndex: 1, anchorResult: _anchor),
    );
    expect(warnings, hasLength(2));
    expect(warnings.first, contains('上傳'));
    expect(warnings.last, contains('錨點'));
  });
}
