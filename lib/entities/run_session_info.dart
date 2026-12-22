class RunSessionInfo {
  String runSessionId;
  String runnerId;
  String runnerName;
  DateTime date;
  int cameraCount;
  int fps;
  double? avgVelocity;
  double? avgAcceleration;
  double? avgStepLength;
  double? totalTime;
  String note;
  String status;

  /// Why the analysis failed, in words for the coach (status "failed" only).
  String? errorMessage;
  int progress;
  List<String> computeLocations;
  String? comparisonGroupId;

  /// New long-jump result: jump | no_takeoff | tracking_lost | error (null when none).
  String? longJumpStatus;
  double? longJumpDistanceM;

  /// Recorded as a long jump (also for results without a long-jump summary).
  bool isLongJump;

  RunSessionInfo({
    required this.runSessionId,
    required this.runnerId,
    required this.runnerName,
    required this.date,
    required this.cameraCount,
    required this.fps,
    this.avgVelocity,
    this.avgAcceleration,
    this.avgStepLength,
    this.totalTime,
    required this.note,
    required this.status,
    this.errorMessage,
    required this.progress,
    this.computeLocations = const [],
    this.comparisonGroupId,
    this.longJumpStatus,
    this.longJumpDistanceM,
    this.isLongJump = false,
  });

  /// A two-camera long jump: the runway camera measures speed, the pit camera after it does not.
  bool get hasPitCamera => (isLongJump || longJumpStatus != null) && cameraCount >= 2;

  factory RunSessionInfo.fromJson(Map<String, dynamic> json) {
    return RunSessionInfo(
      runSessionId: json['runSessionId'],
      runnerId: json['runnerId'],
      runnerName: json['runnerName'],
      date: DateTime.parse(json['date']),
      cameraCount: json['cameraCount'],
      fps: json['fps'],
      avgVelocity: json['avgVelocity'],
      avgAcceleration: json['avgAcceleration'],
      avgStepLength: json['avgStepLength'],
      totalTime: json['totalTime'],
      note: json['note'],
      status: json['status'],
      errorMessage: json['errorMessage'] as String?,
      progress: json['progress'] ?? 0,
      computeLocations: (json['computeLocations'] as List<dynamic>? ?? const [])
          .map((value) => value as String)
          .toList(growable: false),
      comparisonGroupId: json['comparisonGroupId'] as String?,
      longJumpStatus: json['longJumpStatus'] as String?,
      longJumpDistanceM: (json['longJumpDistanceM'] as num?)?.toDouble(),
      isLongJump: json['isLongJump'] == true,
    );
  }
}
