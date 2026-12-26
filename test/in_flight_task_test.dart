import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/sync/in_flight_task.dart';

void main() {
  test('nothing running: waiting returns at once', () async {
    expect(await InFlightTask().waitForCompletion(const Duration(seconds: 1)), isTrue);
  });

  test('waits until the running call finishes', () {
    fakeAsync((async) {
      final task = InFlightTask();
      final call = Completer<void>();
      unawaited(task.run(() => call.future));
      bool? finished;
      task.waitForCompletion(const Duration(seconds: 10)).then((value) => finished = value);

      async.elapse(const Duration(seconds: 2));
      expect(finished, isNull);
      call.complete();
      async.flushMicrotasks();
      expect(finished, isTrue);
    });
  });

  test('knows whether a call is running, also one that fails', () async {
    final task = InFlightTask();
    expect(task.isRunning, isFalse);
    final call = Completer<void>();
    final result = task.run(() => call.future);
    expect(task.isRunning, isTrue);
    call.completeError(Exception('no'));
    await expectLater(result, throwsException);
    expect(task.isRunning, isFalse);
  });

  test('gives up after the limit', () {
    fakeAsync((async) {
      final task = InFlightTask();
      unawaited(task.run(() => Completer<void>().future));
      bool? finished;
      task.waitForCompletion(const Duration(seconds: 10)).then((value) => finished = value);

      async.elapse(const Duration(seconds: 10));
      expect(finished, isFalse);
    });
  });

  test('the caller gets the error; a waiter just sees the call ended', () {
    fakeAsync((async) {
      final task = InFlightTask();
      final call = Completer<void>();
      Object? callerError;
      task.run(() => call.future).catchError((Object e) => callerError = e);
      bool? finished;
      task.waitForCompletion(const Duration(seconds: 10)).then((value) => finished = value);

      call.completeError(StateError('camera busy'));
      async.flushMicrotasks();
      expect(callerError, isA<StateError>());
      expect(finished, isTrue);
    });
  });

  test('after the call ended, waiting returns at once', () {
    fakeAsync((async) {
      final task = InFlightTask();
      unawaited(task.run(() => Future<void>.delayed(const Duration(seconds: 1))));
      async.elapse(const Duration(seconds: 1));
      bool? finished;
      task.waitForCompletion(const Duration(milliseconds: 1)).then((value) => finished = value);
      async.flushMicrotasks();
      expect(finished, isTrue);
    });
  });
}
