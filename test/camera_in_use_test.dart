import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/camera_in_use.dart';
import 'package:frontend/feature/record/record_enums.dart';

void main() {
  test('the camera is free only when idle, connecting or ready and not recording', () {
    for (final status in RecordStatus.values) {
      final busy = status == RecordStatus.recording || status == RecordStatus.uploading;
      expect(isCameraInUse(status: status, isRecordingVideo: false), busy, reason: '$status');
    }
  });

  test('a camera still recording is in use whatever the room says (stop not yet reached)', () {
    for (final status in RecordStatus.values) {
      expect(isCameraInUse(status: status, isRecordingVideo: true), isTrue, reason: '$status');
    }
  });
}
