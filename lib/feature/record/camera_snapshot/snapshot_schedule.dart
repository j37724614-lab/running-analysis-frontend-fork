/// How often a camera shows the host and monitors what it sees: often while the cameras are being
/// set up, rarely during a take, when recording matters more than a fresh picture (a camera that
/// is knocked still sends one right away).
const Duration snapshotIntervalIdle = Duration(seconds: 4);
const Duration snapshotIntervalRecording = Duration(seconds: 10);

/// How often the camera checks whether a snapshot is due.
const Duration snapshotCheckInterval = Duration(seconds: 1);

/// Whether the next snapshot is due at [now], the last one sent at [lastSentAt] (null: none yet).
bool isSnapshotDue({
  required DateTime? lastSentAt,
  required DateTime now,
  required bool isRecording,
}) {
  if (lastSentAt == null) return true;
  final interval = isRecording ? snapshotIntervalRecording : snapshotIntervalIdle;
  return now.difference(lastSentAt) >= interval;
}
