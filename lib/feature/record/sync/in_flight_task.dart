import 'dart:async';

/// Tracks a call in progress so another step can wait for it to finish.
///
/// Used when stopping: on a very short take the stop can arrive while startVideoRecording() has
/// not returned yet. The camera is not "recording" at that moment, and stopping right away would
/// leave this camera without a video.
class InFlightTask {
  Future<void>? _current;

  /// Runs and tracks [task]; its result and errors go to the caller as usual.
  Future<T> run<T>(Future<T> Function() task) {
    final future = task();
    // Waiters only need to know it ended; the caller handles errors.
    _current = future.then<void>((_) {}, onError: (Object _) {});
    return future;
  }

  /// Waits for the last call, if any (one that already ended returns at once). Returns false when
  /// it is still running after [limit].
  Future<bool> waitForCompletion(Duration limit) async {
    final current = _current;
    if (current == null) return true;
    try {
      await current.timeout(limit);
      return true;
    } on TimeoutException {
      return false;
    }
  }
}
