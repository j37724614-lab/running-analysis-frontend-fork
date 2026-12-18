/// How far one camera's video of a take got, as the server tracks it for the host
/// (room status `takeResults`).
enum CameraTakeState {
  /// still recording
  recording,

  /// stopped with a video file; not yet kept
  recorded,

  /// kept on the phone: in its upload queue, in Photos, or downloaded (see [CameraTakeResult.savedTo])
  saved,

  /// stored on the server
  uploaded,

  /// the video is on the phone, but uploading it failed
  uploadFailed,

  /// this camera has no video of the take (see [CameraTakeResult.reason])
  noVideo,

  /// no phone filmed at this position, or it dropped out of the take
  missing,

  /// a state a newer server sends that this App does not know
  unknown,
}

class CameraTakeResult {
  const CameraTakeResult({
    required this.cameraIndex,
    required this.state,
    this.reason,
    this.savedTo,
    this.sizeBytes,
    this.serverSizeBytes,
    this.levelMaxDrift,
  });

  final int cameraIndex;
  final CameraTakeState state;
  final String? reason; // why there is no video (a RecordingFailure name, or missedTake)
  final String? savedTo; // queue, photos or download
  final int? sizeBytes; // the file on the phone
  final int? serverSizeBytes; // the file on the server
  final double? levelMaxDrift; // the most it moved during the take (degrees)

  factory CameraTakeResult.fromJson(Map<String, dynamic> json) => CameraTakeResult(
    cameraIndex: (json['cameraIndex'] as num).toInt(),
    state: CameraTakeState.values.asNameMap()[json['state']] ?? CameraTakeState.unknown,
    reason: json['reason'] as String?,
    savedTo: json['savedTo'] as String?,
    sizeBytes: (json['sizeBytes'] as num?)?.toInt(),
    serverSizeBytes: (json['serverSizeBytes'] as num?)?.toInt(),
    levelMaxDrift: (json['levelMaxDrift'] as num?)?.toDouble(),
  );

  /// Moved enough during the take to say so (the level alert's threshold).
  bool get movedDuringTake => (levelMaxDrift ?? 0) >= 5;

  /// The video is safe where it should end up: on the server, or (record-only) on the phone.
  bool isDone({required bool recordOnly}) =>
      state == CameraTakeState.uploaded || (recordOnly && state == CameraTakeState.saved);

  bool get hasProblem => const {
    CameraTakeState.uploadFailed,
    CameraTakeState.noVideo,
    CameraTakeState.missing,
  }.contains(state);

  /// The server holds a file of another size than the phone did.
  bool get sizeDiffers =>
      sizeBytes != null && serverSizeBytes != null && sizeBytes != serverSizeBytes;
}

/// One take's videos, camera by camera.
class TakeResult {
  const TakeResult({
    required this.recordingSessionId,
    required this.cameras,
    this.startedAt,
    this.runnerName,
    this.recordOnly = false,
  });

  final String recordingSessionId;
  final DateTime? startedAt;
  final String? runnerName;
  final bool recordOnly;
  final List<CameraTakeResult> cameras;

  factory TakeResult.fromJson(Map<String, dynamic> json) => TakeResult(
    recordingSessionId: json['recordingSessionId'] as String? ?? '',
    startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '')?.toLocal(),
    runnerName: json['runnerName'] as String?,
    recordOnly: json['recordOnly'] == true,
    cameras: [
      for (final camera in json['cameras'] as List? ?? const [])
        CameraTakeResult.fromJson(Map<String, dynamic>.from(camera as Map)),
    ],
  );

  int get doneCount => cameras.where((camera) => camera.isDone(recordOnly: recordOnly)).length;

  int get problemCount => cameras.where((camera) => camera.hasProblem).length;

  /// The takes in a room status, newest first; none from an older server or for a camera.
  static List<TakeResult> listFromJson(Object? json) => [
    if (json is List)
      for (final take in json) TakeResult.fromJson(Map<String, dynamic>.from(take as Map)),
  ];
}
