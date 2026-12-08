import 'package:flutter/foundation.dart';

/// This phone's estimate of the server clock, from "sync" probes over the room WebSocket.
///
/// Each probe gives offset = server time - midpoint of the round trip. The estimate is only as
/// accurate as half the round trip, so within a round of probes the shortest round trip wins.
/// A new round replaces the old estimate with its first reply, so the estimate stays current.
class ClockSync {
  Duration _offset = Duration.zero;
  int? _rttMs;
  int? _roundBestRttMs;

  Duration get offset => _offset;

  /// Round trip of the probe in use; null before the first reply.
  int? get rttMs => _rttMs;

  /// A new connection: forget everything.
  void reset() {
    _offset = Duration.zero;
    _rttMs = null;
    _roundBestRttMs = null;
  }

  /// A new round of probes; the current estimate stays in use until the round's first reply.
  void beginRound() => _roundBestRttMs = null;

  void addSample({
    required DateTime clientSend,
    required DateTime serverTime,
    required DateTime clientReceive,
  }) {
    final rtt = clientReceive.difference(clientSend);
    if (rtt.isNegative) return;
    if (_roundBestRttMs != null && rtt.inMilliseconds >= _roundBestRttMs!) return;
    final midpoint = clientSend.add(rtt ~/ 2);
    _offset = serverTime.difference(midpoint);
    _rttMs = _roundBestRttMs = rtt.inMilliseconds;
  }

  DateTime serverNow(DateTime localNow) => localNow.toUtc().add(_offset);
}

/// Waits until the server clock reaches [target] (a start or stop time the server scheduled for
/// every phone in the room). Returns at once when [target] is null or already past, and stops
/// waiting when [isCancelled] turns true.
///
/// Short steps, each re-read from the server clock, instead of one long timer: a long timer can
/// wake late, and the steps shrink as the time gets close.
Future<void> waitUntilServerTime({
  required DateTime? target,
  required DateTime Function() serverNow,
  required bool Function() isCancelled,
}) async {
  if (target == null) return;
  while (!isCancelled()) {
    final remaining = target.difference(serverNow());
    if (remaining.inMilliseconds <= 1) return;
    await Future.delayed(barrierPollStep(remaining));
  }
}

/// 100 ms steps while more than 200 ms remain, then half of what remains, then the last 20 ms
/// in one go.
@visibleForTesting
Duration barrierPollStep(Duration remaining) {
  final remainingMs = remaining.inMilliseconds;
  final stepMs = remainingMs > 200 ? 100 : (remainingMs > 20 ? remainingMs ~/ 2 : remainingMs);
  return Duration(milliseconds: stepMs);
}

/// A time the server sent ("2026-12-08T05:30:00.123Z"); null when missing or unreadable.
DateTime? parseServerTime(Object? raw) => raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
