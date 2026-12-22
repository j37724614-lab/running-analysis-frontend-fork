import 'package:frontend/feature/record/camera_specs/camera_specs.dart';

/// master: the host; slave: a camera; monitor: only watches the cameras' previews (films nothing).
enum RecordRole {
  master,
  slave,
  monitor,
  none;

  /// Sees each camera's preview and level alerts: the host and monitors.
  bool get watchesCameras => this == master || this == monitor;
}

/// The most cameras a room (or a manual upload) films with at once. The server sets no limit.
const int maxCameraCount = 7;

/// The camera counts a host or an uploader can pick: 1 to [maxCameraCount].
final List<int> cameraCountChoices = [for (var count = 1; count <= maxCameraCount; count++) count];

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
  // only watches the cameras' previews: takes no camera position and films nothing
  final bool isMonitor;
  // degrees this camera moved since its anchors were set; null when it did not
  final double? anchorShiftDegrees;
  // the long jump's pit camera: whether its take-off line is locked; null from any other camera
  // (or an older App)
  final bool? takeoffLineLocked;
  // 網路慢模式：這台裝置的待上傳影片數、是否正在上傳
  final int pendingUploadCount;
  final bool isUploading;
  final CameraSpecs? cameraSpecs; // what this device's camera actually delivers
  final String deviceName; // the name its user gave it; empty when none (or an older App)

  RecordMember({
    required this.id,
    this.cameraIndex,
    this.isReady = false,
    this.isMaster = false,
    this.isMonitor = false,
    this.anchorShiftDegrees,
    this.takeoffLineLocked,
    this.pendingUploadCount = 0,
    this.isUploading = false,
    this.cameraSpecs,
    this.deviceName = '',
  });

  factory RecordMember.fromJson(Map<String, dynamic> json) {
    return RecordMember(
      id: json['id'],
      cameraIndex: json['cameraIndex'],
      isReady: json['isReady'] ?? false,
      isMaster: json['isMaster'] ?? false,
      isMonitor: json['isMonitor'] == true,
      anchorShiftDegrees: (json['anchorShiftDegrees'] as num?)?.toDouble(),
      takeoffLineLocked: json['takeoffLineLocked'] as bool?,
      pendingUploadCount: json['pendingUploadCount'] ?? 0,
      isUploading: json['isUploading'] ?? false,
      cameraSpecs: json['cameraSpecs'] is Map<String, dynamic>
          ? CameraSpecs.fromJson(json['cameraSpecs'])
          : null,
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
  setRecordOnly,
  setLongJump,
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
  videoSaved,
  ping,
  pong,
  levelAlert,
  anchorShift,
  takeoffLineLock,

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
