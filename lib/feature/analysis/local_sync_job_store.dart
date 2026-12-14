import 'dart:convert';

import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingLocalSyncJob {
  const PendingLocalSyncJob({required this.request, required this.bundlePath});

  final AnalysisRequest request;
  final String bundlePath;

  Map<String, dynamic> toJson() => {
    'bundlePath': bundlePath,
    'request': {
      'schemaVersion': request.schemaVersion,
      'requestId': request.requestId,
      'comparisonGroupId': request.comparisonGroupId,
      'runnerId': request.runnerId,
      'date': request.date.toIso8601String(),
      'cameraCount': request.cameraCount,
      'fps': request.fps,
      'note': request.note,
      'isLongJump': request.isLongJump,
      'runningDirection': request.runningDirection,
      'generateOverlay': request.generateOverlay,
      'videos': [
        for (final video in request.videos)
          {
            'cameraIndex': video.cameraIndex,
            'fps': video.fps,
            'rotationDegrees': video.rotationDegrees,
            'frameWidth': video.frameWidth,
            'frameHeight': video.frameHeight,
            'path': video.path,
            'tempVideoId': video.tempVideoId,
            if (video.anchors != null)
              'anchors': {
                'points': [for (final point in video.anchors!.points) point.toJson()],
                'leftToMidDistanceM': video.anchors!.leftToMidDistanceM,
                'midToRightDistanceM': video.anchors!.midToRightDistanceM,
                'runwayWidthM': video.anchors!.runwayWidthM,
                if (video.anchors!.boardOffsetM != null)
                  'boardOffsetM': video.anchors!.boardOffsetM,
              },
          },
      ],
    },
  };

  factory PendingLocalSyncJob.fromJson(Map<String, dynamic> json) {
    final requestJson = json['request'] as Map<String, dynamic>;
    final videosJson = requestJson['videos'] as List<dynamic>;
    return PendingLocalSyncJob(
      bundlePath: json['bundlePath'] as String,
      request: AnalysisRequest(
        schemaVersion: requestJson['schemaVersion'] as String,
        requestId: requestJson['requestId'] as String,
        comparisonGroupId: requestJson['comparisonGroupId'] as String?,
        runnerId: requestJson['runnerId'] as String,
        date: DateTime.parse(requestJson['date'] as String),
        cameraCount: requestJson['cameraCount'] as int,
        fps: requestJson['fps'] as int,
        note: requestJson['note'] as String,
        isLongJump: requestJson['isLongJump'] as bool,
        runningDirection: RunningDirection.normalize(requestJson['runningDirection']),
        generateOverlay: requestJson['generateOverlay'] as bool,
        videos: [for (final value in videosJson) _videoFromJson(value as Map<String, dynamic>)],
      ),
    );
  }
}

AnalysisVideoInput _videoFromJson(Map<String, dynamic> json) {
  final anchorJson = json['anchors'] as Map<String, dynamic>?;
  return AnalysisVideoInput(
    cameraIndex: json['cameraIndex'] as int,
    fps: (json['fps'] as num).toDouble(),
    rotationDegrees: json['rotationDegrees'] as int,
    frameWidth: json['frameWidth'] as int,
    frameHeight: json['frameHeight'] as int,
    path: json['path'] as String,
    tempVideoId: json['tempVideoId'] as String?,
    anchors: anchorJson == null
        ? null
        : AnchorResult(
            points: [
              for (final value in anchorJson['points'] as List<dynamic>)
                AnchorPoint(
                  ((value as Map<String, dynamic>)['x'] as num).toDouble(),
                  (value['y'] as num).toDouble(),
                ),
            ],
            leftToMidDistanceM: (anchorJson['leftToMidDistanceM'] as num).toDouble(),
            midToRightDistanceM: (anchorJson['midToRightDistanceM'] as num).toDouble(),
            runwayWidthM: (anchorJson['runwayWidthM'] as num).toDouble(),
            boardOffsetM: (anchorJson['boardOffsetM'] as num?)?.toDouble(),
          ),
  );
}

abstract interface class LocalSyncJobStore {
  Future<void> save(PendingLocalSyncJob job);
  Future<PendingLocalSyncJob?> load();
  Future<void> clear(String requestId);
}

class SharedPreferencesLocalSyncJobStore implements LocalSyncJobStore {
  static const _key = 'pending_local_analysis_sync_v1';

  @override
  Future<void> save(PendingLocalSyncJob job) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key, jsonEncode(job.toJson()));
  }

  @override
  Future<PendingLocalSyncJob?> load() async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      final encoded = preferences.getString(_key);
      if (encoded == null) return null;
      return PendingLocalSyncJob.fromJson(jsonDecode(encoded) as Map<String, dynamic>);
    } on Object {
      await preferences?.remove(_key);
      return null;
    }
  }

  @override
  Future<void> clear(String requestId) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_key);
    if (encoded == null) return;
    try {
      final job = PendingLocalSyncJob.fromJson(jsonDecode(encoded) as Map<String, dynamic>);
      if (job.request.requestId != requestId) return;
    } on Object {
      // Corrupt jobs are not recoverable and should not block future work.
    }
    await preferences.remove(_key);
  }
}
