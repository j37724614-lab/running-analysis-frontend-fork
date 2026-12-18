import 'dart:typed_data';

import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/camera_specs/camera_specs.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/take_results/take_result.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/upload/widget/upload_enums.dart';

class RecordState {
  final RecordRole role;
  final RecordStatus status;
  final String? roomId;
  final List<RecordMember> members;
  final String? error;
  final int? myDeviceInfoIndex; // For Slave to know which camera it is
  final int? myCameraIndex; // Assigned camera index (0-4)
  final String? sharedRunSessionId; // Synced after first upload
  final int expectedCameraCount;
  final bool isRecordingEnabled; // For Master
  final bool isPhysicallyReady; // Track local physical orientation (landscape)

  // Upload Parameters
  final RunnerSource runnerSource;
  final String? runnerId;
  final String? runnerName; // For "Add New Runner" case
  final int fps;
  // this camera's zoom as the built-in Camera numbers it (0.5 = ultra-wide); kept while in the
  // room so the lens and zoom stay those the anchor was set on
  final double cameraZoom;
  final String note;
  final bool isLongJump;
  // 跑步方向 ([RunningDirection]): the host picks it and every camera uploads the same value
  final String runningDirection;
  final AnalysisMode analysisMode;

  // Calibration
  final AnchorResult? anchorResult;

  // Upload Progress
  final bool isAllUploaded;

  // Room Control Request
  final String? pendingControlRequestFrom;
  final bool isWaitingForControlApproval;

  // Slow-network mode (set by the room master) and this device's upload queue
  final bool slowNetworkMode;
  final bool pauseAutoUpload;
  final String? recordingSessionId; // pre-assigned by the room when recording starts
  final DateTime? recordedAt;
  final RecordingSnapshot? stoppedRecording; // this device's last recording, as it stopped
  final int queuedStopCount; // bumped when a slow-mode stop should go straight to the queue
  // the last stopped take misses a camera, or this phone's video runs past it: a copy goes to Photos
  final bool stoppedTakeIncomplete;
  // the last stopped take was record-only: its video goes to Photos, not to the upload queue
  final bool stoppedTakeRecordOnly;
  // 純錄影 (set by the host for the room): the cameras film in sync and each keeps its video;
  // nothing is uploaded or analysed, and no anchors are needed
  final bool recordOnly;
  final List<PendingVideoUpload> uploadQueue;

  // This device's member id in the room (sent by the server in roomStatus)
  final String? myMemberId;
  final int notReadyAlertTick; // bumped when the host tried to start while this device is not ready
  final CameraSpecs? cameraSpecs; // what this device's camera actually delivers
  final int fpsChangedNoticeTick; // bumped when the host changed the FPS this camera follows
  final bool isReconnecting; // the connection dropped; rejoining the room automatically
  // Joined or came back during a take: follows the room's recording but records nothing.
  final bool sittingOutTake;
  // the room has had no host for a while (see RecordController.hostGoneNoticeDelay): nobody can
  // start or stop a take until a phone takes control
  final bool hostGone;
  // host and monitors: how far each camera's video of the last takes got, newest first
  final List<TakeResult> takeResults;
  // this camera moved by this many degrees since its anchors were set; null when it did not
  final double? anchorMovedDegrees;
  // bumped when this camera's user says its anchors still fit after it was moved
  final int anchorConfirmTick;
  // Host: the latest preview of each camera (by camera index), the cameras that were moved since
  // the take started (degrees), and the latest such alert.
  final Map<int, CameraPreviewFrame> cameraPreviews;
  final Map<int, double> cameraLevelShifts;
  final CameraLevelAlert? levelAlert;
  // Camera: the space left on this phone (null when unknown or in no room, so that the next room
  // warns again). Never sent to the room.
  final int? myFreeStorageBytes;

  RecordState({
    this.role = RecordRole.none,
    this.status = RecordStatus.idle,
    this.roomId,
    this.members = const [],
    this.error,
    this.myDeviceInfoIndex,
    this.myCameraIndex,
    this.sharedRunSessionId,
    this.expectedCameraCount = 0,
    this.isRecordingEnabled = false,
    this.isPhysicallyReady = false,
    this.runnerSource = RunnerSource.select,
    this.runnerId,
    this.runnerName,
    this.fps = 60,
    this.cameraZoom = 1.0,
    this.note = '',
    this.isLongJump = false,
    this.runningDirection = RunningDirection.auto,
    this.analysisMode = AnalysisMode.server,
    this.anchorResult,
    this.isAllUploaded = false,
    this.pendingControlRequestFrom,
    this.isWaitingForControlApproval = false,
    this.slowNetworkMode = false,
    this.pauseAutoUpload = false,
    this.recordingSessionId,
    this.recordedAt,
    this.stoppedRecording,
    this.queuedStopCount = 0,
    this.stoppedTakeIncomplete = false,
    this.stoppedTakeRecordOnly = false,
    this.recordOnly = false,
    this.uploadQueue = const [],
    this.myMemberId,
    this.notReadyAlertTick = 0,
    this.cameraSpecs,
    this.fpsChangedNoticeTick = 0,
    this.isReconnecting = false,
    this.sittingOutTake = false,
    this.hostGone = false,
    this.takeResults = const [],
    this.anchorMovedDegrees,
    this.anchorConfirmTick = 0,
    this.cameraPreviews = const {},
    this.cameraLevelShifts = const {},
    this.levelAlert,
    this.myFreeStorageBytes,
  });

  bool get anchorIsSet => anchorResult != null;

  /// This phone can film the next take: held sideways, with its anchors unless the room only
  /// records.
  bool get cameraIsReady => isPhysicallyReady && (recordOnly || anchorIsSet);

  int get pendingQueueCount => uploadQueue.where((item) => item.isPending).length;

  bool get isUploadingQueue =>
      uploadQueue.any((item) => item.status == PendingUploadStatus.uploading);

  RecordState copyWith({
    RecordRole? role,
    RecordStatus? status,
    String? roomId,
    List<RecordMember>? members,
    String? error,
    int? myDeviceInfoIndex,
    int? myCameraIndex,
    String? sharedRunSessionId,
    int? expectedCameraCount,
    bool? isRecordingEnabled,
    bool? isPhysicallyReady,
    RunnerSource? runnerSource,
    String? runnerId,
    String? runnerName,
    int? fps,
    double? cameraZoom,
    String? note,
    bool? isLongJump,
    String? runningDirection,
    AnalysisMode? analysisMode,
    AnchorResult? anchorResult,
    bool? isAllUploaded,
    bool clearAnchor = false,
    bool clearSharedRunSessionId = false,
    String? pendingControlRequestFrom,
    bool? isWaitingForControlApproval,
    bool clearPendingControlRequest = false,
    bool? slowNetworkMode,
    bool? pauseAutoUpload,
    String? recordingSessionId,
    DateTime? recordedAt,
    RecordingSnapshot? stoppedRecording,
    int? queuedStopCount,
    bool? stoppedTakeIncomplete,
    bool? stoppedTakeRecordOnly,
    bool? recordOnly,
    List<PendingVideoUpload>? uploadQueue,
    bool clearRoomId = false,
    bool clearMembers = false,
    bool clearMyCameraIndex = false,
    String? myMemberId,
    int? notReadyAlertTick,
    CameraSpecs? cameraSpecs,
    int? fpsChangedNoticeTick,
    bool? isReconnecting,
    bool? sittingOutTake,
    bool? hostGone,
    List<TakeResult>? takeResults,
    double? anchorMovedDegrees,
    bool clearAnchorMoved = false,
    int? anchorConfirmTick,
    Map<int, CameraPreviewFrame>? cameraPreviews,
    Map<int, double>? cameraLevelShifts,
    CameraLevelAlert? levelAlert,
    int? myFreeStorageBytes,
  }) {
    return RecordState(
      role: role ?? this.role,
      status: status ?? this.status,
      roomId: clearRoomId ? null : (roomId ?? this.roomId),
      members: clearMembers ? const [] : (members ?? this.members),
      error: error,
      myDeviceInfoIndex: myDeviceInfoIndex ?? this.myDeviceInfoIndex,
      myCameraIndex: clearMyCameraIndex ? null : (myCameraIndex ?? this.myCameraIndex),
      sharedRunSessionId: clearSharedRunSessionId
          ? null
          : (sharedRunSessionId ?? this.sharedRunSessionId),
      expectedCameraCount: expectedCameraCount ?? this.expectedCameraCount,
      isRecordingEnabled: isRecordingEnabled ?? this.isRecordingEnabled,
      isPhysicallyReady: isPhysicallyReady ?? this.isPhysicallyReady,
      runnerSource: runnerSource ?? this.runnerSource,
      runnerId: runnerId ?? this.runnerId,
      runnerName: runnerName ?? this.runnerName,
      fps: fps ?? this.fps,
      cameraZoom: cameraZoom ?? this.cameraZoom,
      note: note ?? this.note,
      isLongJump: isLongJump ?? this.isLongJump,
      runningDirection: runningDirection ?? this.runningDirection,
      analysisMode: analysisMode ?? this.analysisMode,
      anchorResult: clearAnchor ? null : (anchorResult ?? this.anchorResult),
      isAllUploaded: isAllUploaded ?? this.isAllUploaded,
      pendingControlRequestFrom: clearPendingControlRequest
          ? null
          : (pendingControlRequestFrom ?? this.pendingControlRequestFrom),
      isWaitingForControlApproval: isWaitingForControlApproval ?? this.isWaitingForControlApproval,
      slowNetworkMode: slowNetworkMode ?? this.slowNetworkMode,
      pauseAutoUpload: pauseAutoUpload ?? this.pauseAutoUpload,
      recordingSessionId: recordingSessionId ?? this.recordingSessionId,
      recordedAt: recordedAt ?? this.recordedAt,
      stoppedRecording: stoppedRecording ?? this.stoppedRecording,
      queuedStopCount: queuedStopCount ?? this.queuedStopCount,
      stoppedTakeIncomplete: stoppedTakeIncomplete ?? this.stoppedTakeIncomplete,
      stoppedTakeRecordOnly: stoppedTakeRecordOnly ?? this.stoppedTakeRecordOnly,
      recordOnly: recordOnly ?? this.recordOnly,
      uploadQueue: uploadQueue ?? this.uploadQueue,
      myMemberId: myMemberId ?? this.myMemberId,
      notReadyAlertTick: notReadyAlertTick ?? this.notReadyAlertTick,
      cameraSpecs: cameraSpecs ?? this.cameraSpecs,
      fpsChangedNoticeTick: fpsChangedNoticeTick ?? this.fpsChangedNoticeTick,
      isReconnecting: isReconnecting ?? this.isReconnecting,
      sittingOutTake: sittingOutTake ?? this.sittingOutTake,
      hostGone: hostGone ?? this.hostGone,
      takeResults: takeResults ?? this.takeResults,
      anchorMovedDegrees: clearAnchorMoved ? null : (anchorMovedDegrees ?? this.anchorMovedDegrees),
      anchorConfirmTick: anchorConfirmTick ?? this.anchorConfirmTick,
      cameraPreviews: cameraPreviews ?? this.cameraPreviews,
      cameraLevelShifts: cameraLevelShifts ?? this.cameraLevelShifts,
      levelAlert: levelAlert ?? this.levelAlert,
      myFreeStorageBytes: clearRoomId ? null : (myFreeStorageBytes ?? this.myFreeStorageBytes),
    );
  }
}

/// What a camera last showed, as the host received it.
class CameraPreviewFrame {
  const CameraPreviewFrame({required this.jpeg, required this.receivedAt, this.roll, this.pitch});

  final Uint8List jpeg;
  final DateTime receivedAt;
  // the camera's level when it was taken; null without level sensors
  final double? roll;
  final double? pitch;
}

/// A camera was knocked or moved by [driftDegrees] (null when it did not say).
class CameraLevelAlert {
  const CameraLevelAlert({
    required this.cameraIndex,
    required this.driftDegrees,
    required this.isRecording,
  });

  final int? cameraIndex;
  final double? driftDegrees;
  final bool isRecording;
}
