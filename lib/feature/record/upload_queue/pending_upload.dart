import 'dart:typed_data';

import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:mime/mime.dart';

enum PendingUploadStatus { queued, uploading, completed, failed }

/// The recording's settings when it stopped: everything a queued video needs to upload on its own
/// later, after the room has moved on to the next runner.
class RecordingSnapshot {
  /// Pre-assigned by the room when recording started; every camera uploads into this session.
  final String? runSessionId;
  final String? runnerId;
  final String? runnerName;
  final DateTime recordedAt;
  final int cameraIndex;
  final int cameraCount;
  final int fps;
  final String note;
  final bool isLongJump;
  final AnchorResult? anchors;

  const RecordingSnapshot({
    this.runSessionId,
    this.runnerId,
    this.runnerName,
    required this.recordedAt,
    required this.cameraIndex,
    required this.cameraCount,
    required this.fps,
    required this.note,
    required this.isLongJump,
    this.anchors,
  });

  Map<String, dynamic> toJson() => {
    'runSessionId': runSessionId,
    'runnerId': runnerId,
    'runnerName': runnerName,
    'recordedAt': recordedAt.toIso8601String(),
    'cameraIndex': cameraIndex,
    'cameraCount': cameraCount,
    'fps': fps,
    'note': note,
    'isLongJump': isLongJump,
    if (anchors != null)
      'anchors': {
        'points': [for (final point in anchors!.points) point.toJson()],
        'leftToMidDistanceM': anchors!.leftToMidDistanceM,
        'midToRightDistanceM': anchors!.midToRightDistanceM,
        'runwayWidthM': anchors!.runwayWidthM,
      },
  };

  factory RecordingSnapshot.fromJson(Map<String, dynamic> json) {
    final anchors = json['anchors'] as Map<String, dynamic>?;
    return RecordingSnapshot(
      runSessionId: json['runSessionId'] as String?,
      runnerId: json['runnerId'] as String?,
      runnerName: json['runnerName'] as String?,
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      cameraIndex: json['cameraIndex'] as int,
      cameraCount: json['cameraCount'] as int,
      fps: json['fps'] as int,
      note: json['note'] as String,
      isLongJump: json['isLongJump'] as bool,
      anchors: anchors == null
          ? null
          : AnchorResult(
              points: [
                for (final value in anchors['points'] as List<dynamic>)
                  AnchorPoint(
                    ((value as Map<String, dynamic>)['x'] as num).toDouble(),
                    (value['y'] as num).toDouble(),
                  ),
              ],
              leftToMidDistanceM: (anchors['leftToMidDistanceM'] as num).toDouble(),
              midToRightDistanceM: (anchors['midToRightDistanceM'] as num).toDouble(),
              runwayWidthM: (anchors['runwayWidthM'] as num).toDouble(),
            ),
    );
  }
}

/// One camera's recorded video waiting in this device's upload queue.
class PendingVideoUpload {
  final String id;
  final RecordingSnapshot snapshot;
  final Uint8List bytes;
  final String filename;
  final String mimeType;
  final PendingUploadStatus status;
  final String? error;

  const PendingVideoUpload({
    required this.id,
    required this.snapshot,
    required this.bytes,
    required this.filename,
    required this.mimeType,
    this.status = PendingUploadStatus.queued,
    this.error,
  });

  double get sizeInMb => bytes.lengthInBytes / (1024 * 1024);

  /// Still needs uploading (or a retry).
  bool get isPending => status != PendingUploadStatus.completed;

  /// The name a backup download gets, e.g. 王小明_cam2_20261207-153000.mp4, so several backups
  /// can be told apart. [runnerName] is passed in: the snapshot may only hold the runner's id.
  String backupFilename(String runnerName) {
    final runner = runnerName
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final t = snapshot.recordedAt;
    String two(int v) => v.toString().padLeft(2, '0');
    final time = '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
    final dot = filename.lastIndexOf('.');
    final ext = dot > 0
        ? filename.substring(dot + 1).toLowerCase()
        : (extensionFromMime(mimeType) ?? 'mp4');
    return '${runner.isEmpty ? 'runner' : runner}_cam${snapshot.cameraIndex + 1}_$time.$ext';
  }

  PendingVideoUpload copyWith({PendingUploadStatus? status, String? error}) => PendingVideoUpload(
    id: id,
    snapshot: snapshot,
    bytes: bytes,
    filename: filename,
    mimeType: mimeType,
    status: status ?? this.status,
    error: error,
  );

  /// Everything but the video bytes, which the stores keep separately.
  Map<String, dynamic> toMetaJson() => {
    'id': id,
    'snapshot': snapshot.toJson(),
    'filename': filename,
    'mimeType': mimeType,
    'status': status.name,
    'error': error,
  };

  /// An item stored while uploading was interrupted, so it goes back to the queue.
  factory PendingVideoUpload.fromMetaJson(Map<String, dynamic> meta, Uint8List bytes) {
    final status = PendingUploadStatus.values.byName(meta['status'] as String);
    return PendingVideoUpload(
      id: meta['id'] as String,
      snapshot: RecordingSnapshot.fromJson(meta['snapshot'] as Map<String, dynamic>),
      bytes: bytes,
      filename: meta['filename'] as String,
      mimeType: meta['mimeType'] as String,
      status: status == PendingUploadStatus.uploading ? PendingUploadStatus.queued : status,
      error: meta['error'] as String?,
    );
  }
}
