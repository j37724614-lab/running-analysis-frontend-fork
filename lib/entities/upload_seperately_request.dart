import 'package:frontend/entities/anchor_result.dart';
import 'package:intl/intl.dart';

/// A take to be created on the server with its first uploaded camera.
class NewRunSession {
  const NewRunSession({
    this.id,
    required this.runnerId,
    required this.date,
    required this.cameraCount,
    required this.fps,
    required this.note,
    required this.isLongJump,
    required this.runningDirection,
  });

  /// Pre-assigned by the recording room, so every camera uploads into the same session; null lets
  /// the server choose one.
  final String? id;
  final String runnerId;
  final DateTime date;
  final int cameraCount;
  final int fps;
  final String note;
  final bool isLongJump;

  /// One of `RunningDirection.values`.
  final String runningDirection;

  Map<String, dynamic> toJson() => {
    'runnerId': runnerId,
    if (id != null) 'runSessionId': id,
    'date': DateFormat('yyyy-MM-dd HH:mm:ss').format(date),
    'cameraCount': cameraCount,
    'fps': fps,
    'note': note,
    'isLongJump': isLongJump,
    'runningDirection': runningDirection,
  };
}

/// One camera's video, already uploaded as [tempVideoId], with its anchors if they were set.
class CameraVideo {
  const CameraVideo({required this.cameraIndex, required this.tempVideoId, required this.anchors});

  final int cameraIndex;
  final String tempVideoId;
  final AnchorResult? anchors;

  Map<String, dynamic> toJson() => {
    'cameraIndex': cameraIndex,
    'tempVideoId': tempVideoId,
    'anchors': anchors?.toJson(),
  };
}
