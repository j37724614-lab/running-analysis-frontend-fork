import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/camera_snapshot/snapshot_schedule.dart';

void main() {
  final sent = DateTime(2026, 12, 18, 10);

  bool due(int secondsLater, {bool isRecording = false}) => isSnapshotDue(
    lastSentAt: sent,
    now: sent.add(Duration(seconds: secondsLater)),
    isRecording: isRecording,
  );

  test('the first snapshot is due right away', () {
    expect(isSnapshotDue(lastSentAt: null, now: sent, isRecording: false), isTrue);
    expect(isSnapshotDue(lastSentAt: null, now: sent, isRecording: true), isTrue);
  });

  test('every 4 seconds while the cameras are set up', () {
    expect(due(3), isFalse);
    expect(due(4), isTrue);
  });

  test('every 10 seconds during a take', () {
    expect(due(4, isRecording: true), isFalse);
    expect(due(9, isRecording: true), isFalse);
    expect(due(10, isRecording: true), isTrue);
  });
}
