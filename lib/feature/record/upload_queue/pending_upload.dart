import 'dart:typed_data';

import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/entities/takeoff_board_line.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/record/upload_queue/video_file/video_file.dart';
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
  final String runningDirection;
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
    this.runningDirection = RunningDirection.auto,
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
    'runningDirection': runningDirection,
    if (anchors != null)
      'anchors': {
        'points': [for (final point in anchors!.points) point.toJson()],
        'leftToMidDistanceM': anchors!.leftToMidDistanceM,
        'midToRightDistanceM': anchors!.midToRightDistanceM,
        'runwayWidthM': anchors!.runwayWidthM,
        if (anchors!.takeoffLine != null) 'takeoffLine': anchors!.takeoffLine!.toJson(),
        if (anchors!.boardOffsetM != null) 'boardOffsetM': anchors!.boardOffsetM,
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
      // queued before 跑步方向 existed → auto
      runningDirection: RunningDirection.normalize(json['runningDirection']),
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
              takeoffLine: TakeoffBoardLine.fromJson(anchors['takeoffLine']),
              boardOffsetM: (anchors['boardOffsetM'] as num?)?.toDouble(),
            ),
    );
  }
}

/// One camera's recorded video waiting in this device's upload queue. The video is a file on the
/// phone ([path], the App: read only while uploading) or in memory ([bytes], the web). Once it is
/// uploaded the item no longer holds it: a day of takes must not pile up in memory.
class PendingVideoUpload {
  final String id;
  final RecordingSnapshot snapshot;
  final Uint8List? bytes;
  final String? path;
  final int sizeInBytes;
  final String filename;
  final String mimeType;
  final PendingUploadStatus status;
  final String? error;

  PendingVideoUpload({
    required this.id,
    required this.snapshot,
    this.bytes,
    this.path,
    int? sizeInBytes,
    required this.filename,
    required this.mimeType,
    this.status = PendingUploadStatus.queued,
    this.error,
  }) : sizeInBytes = sizeInBytes ?? bytes?.lengthInBytes ?? 0;

  double get sizeInMb => sizeInBytes / (1024 * 1024);

  /// What the upload sends: the file is streamed from the phone, the bytes from memory.
  UploadVideoFile get videoFile => bytes != null
      ? UploadVideoFile(bytes: bytes!, filename: filename, mimeType: mimeType)
      : UploadVideoFile.onDisk(
          path: path!,
          length: sizeInBytes,
          filename: filename,
          mimeType: mimeType,
        );

  /// The whole video, for a backup download.
  Future<Uint8List> readBytes() async => bytes ?? await readVideoFile(path!);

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
    final time =
        '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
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
    path: path,
    sizeInBytes: sizeInBytes,
    filename: filename,
    mimeType: mimeType,
    status: status ?? this.status,
    error: error,
  );

  /// The video is now the file at [path] (kept by the queue store), no longer in memory.
  PendingVideoUpload storedAt(String path) => PendingVideoUpload(
    id: id,
    snapshot: snapshot,
    path: path,
    sizeInBytes: sizeInBytes,
    filename: filename,
    mimeType: mimeType,
    status: status,
    error: error,
  );

  /// Uploaded: listed as done, without its video (the server has it).
  PendingVideoUpload uploaded() => PendingVideoUpload(
    id: id,
    snapshot: snapshot,
    sizeInBytes: sizeInBytes,
    filename: filename,
    mimeType: mimeType,
    status: PendingUploadStatus.completed,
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
  factory PendingVideoUpload.fromMetaJson(
    Map<String, dynamic> meta, {
    Uint8List? bytes,
    String? path,
    int? sizeInBytes,
  }) {
    final status = PendingUploadStatus.values.byName(meta['status'] as String);
    return PendingVideoUpload(
      id: meta['id'] as String,
      snapshot: RecordingSnapshot.fromJson(meta['snapshot'] as Map<String, dynamic>),
      bytes: bytes,
      path: path,
      sizeInBytes: sizeInBytes,
      filename: meta['filename'] as String,
      mimeType: meta['mimeType'] as String,
      status: status == PendingUploadStatus.uploading ? PendingUploadStatus.queued : status,
      error: meta['error'] as String?,
    );
  }
}
