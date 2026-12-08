import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/sync/clock_sync.dart';

import 'helpers/fake_record_channel.dart';

class _TestAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('token', 'tester');
}

RecordController _controller() {
  final container = ProviderContainer(
    overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
  );
  addTearDown(container.dispose);
  container.listen(recordControllerProvider, (_, _) {});
  return container.read(recordControllerProvider.notifier);
}

String _iso(DateTime time) => time.toUtc().toIso8601String();

void main() {
  group('ClockSync', () {
    final t0 = DateTime.utc(2026, 12, 8, 5, 30);

    test('the server is ahead by its time minus the middle of the round trip', () {
      final clock = ClockSync()
        ..addSample(
          clientSend: t0,
          serverTime: t0.add(const Duration(milliseconds: 1050)),
          clientReceive: t0.add(const Duration(milliseconds: 100)),
        );

      expect(clock.offset, const Duration(milliseconds: 1000));
      expect(clock.rttMs, 100);
      expect(clock.serverNow(t0), t0.add(const Duration(seconds: 1)));
    });

    test('keeps the probe with the shortest round trip', () {
      final clock = ClockSync()
        ..addSample(
          clientSend: t0,
          serverTime: t0.add(const Duration(milliseconds: 1050)),
          clientReceive: t0.add(const Duration(milliseconds: 100)),
        )
        ..addSample(
          clientSend: t0,
          serverTime: t0.add(const Duration(milliseconds: 2000)),
          clientReceive: t0.add(const Duration(milliseconds: 400)),
        );

      expect(clock.offset, const Duration(milliseconds: 1000));
      expect(clock.rttMs, 100);
    });

    test('a slower probe is replaced by a faster one', () {
      final clock = ClockSync()
        ..addSample(
          clientSend: t0,
          serverTime: t0.add(const Duration(milliseconds: 2000)),
          clientReceive: t0.add(const Duration(milliseconds: 400)),
        )
        ..addSample(
          clientSend: t0,
          serverTime: t0.add(const Duration(milliseconds: 1050)),
          clientReceive: t0.add(const Duration(milliseconds: 100)),
        );

      expect(clock.offset, const Duration(milliseconds: 1000));
    });

    test('a new round keeps the old estimate until its first reply, then replaces it', () {
      final clock = ClockSync()
        ..addSample(
          clientSend: t0,
          serverTime: t0.add(const Duration(milliseconds: 1050)),
          clientReceive: t0.add(const Duration(milliseconds: 100)),
        )
        ..beginRound();
      expect(clock.offset, const Duration(milliseconds: 1000));

      clock.addSample(
        clientSend: t0,
        serverTime: t0.add(const Duration(milliseconds: 2000)),
        clientReceive: t0.add(const Duration(milliseconds: 400)),
      );
      expect(clock.offset, const Duration(milliseconds: 1800));
      expect(clock.rttMs, 400);
    });

    test('reset forgets the estimate', () {
      final clock = ClockSync()
        ..addSample(
          clientSend: t0,
          serverTime: t0.add(const Duration(milliseconds: 1050)),
          clientReceive: t0.add(const Duration(milliseconds: 100)),
        )
        ..reset();

      expect(clock.offset, Duration.zero);
      expect(clock.rttMs, isNull);
    });
  });

  group('waiting for the scheduled time', () {
    test('steps shrink as the time gets close', () {
      expect(
        barrierPollStep(const Duration(milliseconds: 1500)),
        const Duration(milliseconds: 100),
      );
      expect(barrierPollStep(const Duration(milliseconds: 120)), const Duration(milliseconds: 60));
      expect(barrierPollStep(const Duration(milliseconds: 15)), const Duration(milliseconds: 15));
    });

    test('returns at once without a time or when the time has passed', () async {
      final watch = Stopwatch()..start();
      await waitUntilServerTime(target: null, serverNow: DateTime.now, isCancelled: () => false);
      await waitUntilServerTime(
        target: DateTime.now().subtract(const Duration(seconds: 1)),
        serverNow: DateTime.now,
        isCancelled: () => false,
      );
      expect(watch.elapsedMilliseconds, lessThan(20));
    });

    test('returns when the server clock reaches the time', () async {
      final target = DateTime.now().add(const Duration(milliseconds: 80));
      await waitUntilServerTime(target: target, serverNow: DateTime.now, isCancelled: () => false);
      expect(DateTime.now().isBefore(target), isFalse);
      expect(DateTime.now().difference(target).inMilliseconds, lessThan(30));
    });

    test('uses the server clock, not this phone\'s clock', () async {
      // The server is 300 ms ahead, so a time 200 ms ahead on the server has already passed.
      final watch = Stopwatch()..start();
      await waitUntilServerTime(
        target: DateTime.now().add(const Duration(milliseconds: 200)),
        serverNow: () => DateTime.now().add(const Duration(milliseconds: 300)),
        isCancelled: () => false,
      );
      expect(watch.elapsedMilliseconds, lessThan(20));
    });

    test('stops waiting when cancelled', () async {
      final watch = Stopwatch()..start();
      await waitUntilServerTime(
        target: DateTime.now().add(const Duration(seconds: 5)),
        serverNow: DateTime.now,
        isCancelled: () => watch.elapsedMilliseconds > 150,
      );
      expect(watch.elapsedMilliseconds, lessThan(500));
    });
  });

  group('RecordController', () {
    test('a sync reply sets this phone\'s view of the server clock', () {
      final controller = _controller();
      final sentAt = DateTime.now().toUtc().subtract(const Duration(milliseconds: 20));

      controller.receive(
        jsonEncode({
          'type': 'sync',
          'data': {
            'clientSendTime': _iso(sentAt),
            'serverTime': _iso(sentAt.add(const Duration(seconds: 10))),
          },
        }),
      );

      final ahead = controller.serverNow().difference(DateTime.now().toUtc());
      expect(ahead.inMilliseconds, closeTo(10000, 200));
    });

    test('a sync reply that is not a clock probe is ignored', () {
      final controller = _controller();
      controller.receive(jsonEncode({'type': 'sync', 'data': {}}));

      final ahead = controller.serverNow().difference(DateTime.now().toUtc());
      expect(ahead.inMilliseconds.abs(), lessThan(50));
    });

    test('keeps the start and stop times the server scheduled', () {
      final controller = _controller();
      final start = DateTime.utc(2026, 12, 8, 5, 30, 2);
      final stop = DateTime.utc(2026, 12, 8, 5, 30, 9);

      controller.receive(
        jsonEncode({
          'type': 'startRecording',
          'data': {'scheduledStartTime': '2026-12-08T05:30:02.000Z'},
        }),
      );
      expect(controller.scheduledStartTime, start);
      expect(controller.scheduledStopTime, isNull);

      controller.receive(
        jsonEncode({
          'type': 'stopRecording',
          'data': {'scheduledStopTime': '2026-12-08T05:30:09.000Z'},
        }),
      );
      expect(controller.scheduledStartTime, start);
      expect(controller.scheduledStopTime, stop);

      controller.receive(jsonEncode({'type': 'startRecording', 'data': {}}));
      expect(controller.scheduledStartTime, isNull);
      expect(controller.scheduledStopTime, isNull);
    });

    test('a camera without a video tells the server why', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async);

        h.controller.reportSyncTiming(stopLateMs: 3, failure: RecordingFailure.notRecording);
        h.controller.reportSyncTiming(stopLateMs: 3, failure: RecordingFailure.stopFailed);
        h.controller.reportSyncTiming(startLateMs: 1, stopLateMs: 3);
        async.flushMicrotasks();

        final reports = h.channel.sentData('syncReport');
        expect(reports.map((report) => report['failureReason']), [
          'notRecording',
          'stopFailed',
          null,
        ]);
        expect(reports.last['stopLateMs'], 3);
        h.container.dispose();
      });
    });

    test('lateness is measured on the server clock', () {
      final controller = _controller();
      final now = controller.serverNow();

      expect(controller.msLate(null), isNull);
      expect(controller.msLate(now.subtract(const Duration(milliseconds: 500))), closeTo(500, 50));
      expect(controller.msLate(now.add(const Duration(milliseconds: 500))), closeTo(-500, 50));
    });
  });
}
