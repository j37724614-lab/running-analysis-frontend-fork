import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/level/camera_level_model.dart';
import 'package:frontend/feature/record/level/level_shift_monitor.dart';

import 'helpers/fake_record_channel.dart';

CameraLevelData _level(double roll, double pitch) =>
    CameraLevelData(roll: roll, pitch: pitch, isAvailable: true);

void main() {
  final now = DateTime(2026, 12, 10, 14);

  group('the level of a take', () {
    test('keeps the starting angle and the largest move from it during the take', () {
      final monitor = LevelShiftMonitor()..startRecording(_level(-0.4, 1.2));
      monitor.update(_level(0.6, 1.2), now); // roll moved 1.0
      monitor.update(_level(-0.4, 4.7), now); // pitch moved 3.5
      monitor.update(_level(-0.2, 1.0), now); // back near the start

      final take = monitor.stopRecording()!;

      expect((take.start.roll, take.start.pitch), (-0.4, 1.2));
      expect(take.maxDrift, closeTo(3.5, 1e-9));
    });

    test('a take that started without a level reports none', () {
      final monitor = LevelShiftMonitor()..startRecording(null);
      monitor.update(_level(3, 3), now);

      expect(monitor.stopRecording(), isNull);
    });

    test('a stop without a take reports none, and the next take starts from zero', () {
      final monitor = LevelShiftMonitor();
      expect(monitor.stopRecording(), isNull);

      monitor
        ..startRecording(_level(0, 0))
        ..update(_level(8, 0), now)
        ..stopRecording()
        ..startRecording(_level(0, 0));

      expect(monitor.stopRecording()!.maxDrift, 0);
    });

    test('goes into the sync report in degrees to one decimal', () {
      expect(syncReportLevelFields(null), isEmpty);
      expect(
        syncReportLevelFields(TakeLevel(start: _level(-0.44, 1.25), maxDrift: 6.549)),
        {'levelStartRoll': -0.4, 'levelStartPitch': 1.3, 'levelMaxDrift': 6.5},
      );
    });
  });

  test('the sync report carries the take level and both scheduled times', () {
    fakeAsync((async) {
      final h = RecordHarness();
      h.joinAsCamera(async);
      h.controller.receive(
        jsonEncode({
          'type': 'startRecording',
          'data': {'scheduledStartTime': '2026-12-10T05:30:00.123Z', 'recordingSessionId': 'take-1'},
        }),
      );
      h.controller.receive(
        jsonEncode({
          'type': 'stopRecording',
          'data': {'scheduledStopTime': '2026-12-10T05:30:09.500Z'},
        }),
      );

      h.controller.reportSyncTiming(
        startLateMs: 12,
        stopLateMs: -4,
        takeLevel: TakeLevel(start: _level(-0.4, 1.2), maxDrift: 6.5),
      );
      async.flushMicrotasks();

      final report = h.channel.sentData('syncReport').single;
      expect(report['scheduledStartTime'], '2026-12-10T05:30:00.123Z');
      expect(report['scheduledStopTime'], '2026-12-10T05:30:09.500Z');
      expect(report['levelStartRoll'], -0.4);
      expect(report['levelStartPitch'], 1.2);
      expect(report['levelMaxDrift'], 6.5);
      h.container.dispose();
    });
  });
}
