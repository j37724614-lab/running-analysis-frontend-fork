import 'package:frontend/feature/record/camera_specs/camera_specs.dart';

enum RecordRole { master, slave, none }

enum RecordStatus { idle, connecting, ready, recording, uploading, finished }

/// Why this camera has no video of a take, or could not upload it (sent with its sync report; the
/// server tells the room, see [RecordMessageType.cameraFailed]).
enum RecordingFailure {
  /// starting the camera failed or timed out
  startFailed,

  /// the camera was not recording when the stop came (the start failed or never happened)
  notRecording,

  /// stopping the camera failed
  stopFailed,

  /// the video could not be read or kept for upload
  notSaved,

  /// the video is kept on this phone, but uploading it failed
  uploadFailed,
}

class RecordMember {
  final String id;
  final int? cameraIndex;
  final bool isReady;
  final bool isMaster;
  // 網路慢模式：這台裝置的待上傳影片數、是否正在上傳
  final int pendingUploadCount;
  final bool isUploading;
  final CameraSpecs? cameraSpecs; // what this device's camera actually delivers
  final int? freeStorageBytes; // space left on this device; null when unknown
  final String deviceName; // the name its user gave it; empty when none (or an older App)

  RecordMember({
    required this.id,
    this.cameraIndex,
    this.isReady = false,
    this.isMaster = false,
    this.pendingUploadCount = 0,
    this.isUploading = false,
    this.cameraSpecs,
    this.freeStorageBytes,
    this.deviceName = '',
  });

  factory RecordMember.fromJson(Map<String, dynamic> json) {
    return RecordMember(
      id: json['id'],
      cameraIndex: json['cameraIndex'],
      isReady: json['isReady'] ?? false,
      isMaster: json['isMaster'] ?? false,
      pendingUploadCount: json['pendingUploadCount'] ?? 0,
      isUploading: json['isUploading'] ?? false,
      cameraSpecs: json['cameraSpecs'] is Map<String, dynamic>
          ? CameraSpecs.fromJson(json['cameraSpecs'])
          : null,
      freeStorageBytes: json['freeStorageBytes'] as int?,
      deviceName: json['deviceName'] is String ? json['deviceName'] : '',
    );
  }
}

enum RecordMessageType {
  createRoom,
  joinRoom,
  roomStatus,
  startRecording,
  stopRecording,
  uploadComplete,
  updateReady,
  cameraPreview,
  error,
  requestControl,
  respondControlRequest,
  controlRequest,
  controlGranted,
  controlRevoked,
  controlRejected,
  setSlowNetworkMode,
  updateQueueStatus,
  triggerQueueUpload,
  notifyNotReady,
  kickMember,
  kicked,
  roomClosed,
  updateDeviceName,
  leaveRoom,
  updateCameraInfo,
  setFps,
  sync,
  syncReport,
  ping,
  pong,
  levelAlert,
  updateStorage,

  /// from the server: a camera has no video of a take, or could not upload it
  cameraFailed,
}

class RecordMessage {
  final RecordMessageType type;
  final Map<String, dynamic> data;

  RecordMessage({required this.type, required this.data});

  factory RecordMessage.fromJson(Map<String, dynamic> json) {
    return RecordMessage(
      type: RecordMessageType.values.byName(json['type']),
      data: json['data'] ?? {},
    );
  }

  Map<String, dynamic> toJson() => {'type': type.name, 'data': data};
}
