import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/entities/takeoff_board_line.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/upload_seperately_request.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/analysis/analysis_run_controller.dart';
import 'package:frontend/feature/analysis/uuid_v4.dart';
import 'package:frontend/feature/record/camera_specs/camera_specs.dart';
import 'package:frontend/feature/record/device_name_store.dart';
import 'package:frontend/feature/record/last_host_room_store.dart';
import 'package:frontend/feature/record/level/camera_level_model.dart';
import 'package:frontend/feature/record/level/level_shift_monitor.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/recorded_local_analysis_request.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/storage/free_storage.dart';
import 'package:frontend/feature/record/sync/clock_sync.dart';
import 'package:frontend/feature/record/take_results/take_result.dart';
import 'package:frontend/feature/record/live_upload/live_upload.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:frontend/feature/upload/widget/upload_enums.dart';
import 'package:frontend/feature/upload/upload_controller.dart';
import 'package:frontend/utils/api.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

RecordState localRecordingCompletedState(RecordState state, {required String runSessionId}) => state
    .copyWith(status: RecordStatus.ready, sharedRunSessionId: runSessionId, isAllUploaded: true);

class RecordController extends StateNotifier<RecordState> {
  WebSocketChannel? _channel;
  final Ref _ref;
  final WebSocketChannel Function(Uri) _connectChannel;
  final Future<int?> Function() _readFreeStorage;

  RecordController(
    this._ref, {
    @visibleForTesting WebSocketChannel Function(Uri)? connectChannel,
    @visibleForTesting Future<int?> Function()? readFreeStorage,
  }) : _connectChannel = connectChannel ?? WebSocketChannel.connect,
       _readFreeStorage = readFreeStorage ?? readFreeStorageBytes,
       super(RecordState()) {
    _checkedState = state;
    addListener(_keepTakeoffLineReported, fireImmediately: false);
    _ref.listen<AnalysisRunState>(analysisRunControllerProvider, _onAnalysisRunChanged);
    unawaited(_restoreUploadQueue());
    unawaited(_loadDeviceName());
  }

  UploadQueueStore get _queueStore => _ref.read(uploadQueueStoreProvider);
  bool _isQueueWorkerRunning = false;

  String? _activeLocalRequestId;

  // Every phone starts and stops at the same moment on the server clock (see waitForScheduledStart).
  final ClockSync _clock = ClockSync();
  static const int _clockProbesPerRound = 5;
  int _clockProbesLeft = 0;
  DateTime? _scheduledStartTime;
  DateTime? _scheduledStopTime;

  // A dropped connection does not throw the phone out of the room: it rejoins by itself.
  // Random per app launch: the server recognises a phone that comes back on a new connection and
  // replaces its old entry. Per launch rather than stored, so two browser tabs are two phones; a
  // host going back to its room after the App closed takes the one it had there.
  String _deviceId = _newDeviceId();
  // The name this phone was given; kept on the phone and sent with every create, join and rejoin.
  String _deviceName = '';
  String get deviceName => _deviceName;
  static const Duration _heartbeatInterval = Duration(seconds: 2);
  // Nothing heard for ~6 s: e.g. walked out of Wi-Fi, which the socket itself does not report.
  static const int _silentHeartbeatsBeforeDrop = 3;
  static const int _maxRejoinDelaySeconds = 5;

  /// A host whose connection drops usually rejoins within seconds: only a room without one for
  /// this long tells its phones (see [RecordState.hostGone]).
  static const Duration hostGoneNoticeDelay = Duration(seconds: 10);
  Timer? _hostGoneTimer;
  static const Duration _rejoinGiveUpAfter = Duration(minutes: 15);
  Timer? _heartbeatTimer;
  int _silentHeartbeats = 0;
  Timer? _rejoinTimer;
  int _rejoinAttempts = 0;
  Duration _rejoinWaited = Duration.zero;
  // The take this host last pressed stop for: sent again after a rejoin if it is still running.
  String? _stopPendingFor;
  // A camera's space, checked every minute while in a room (see _checkFreeStorage).
  static const Duration _storageCheckInterval = Duration(minutes: 1);
  Timer? _storageTimer;
  // This host's room settings while it opens its room again (the new room has the defaults).
  ({bool slowNetworkMode, bool pauseAutoUpload})? _recreatedRoomSettings;

  static String _newDeviceId() {
    final random = Random.secure();
    return List.generate(8, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  String get _wsUrl {
    if (kIsWeb) {
      final base = Uri.base;
      final isSecure = base.scheme == 'https';
      final wsScheme = isSecure ? 'wss' : 'ws';
      if (base.host == 'localhost' || base.host == '127.0.0.1') {
        return '$wsScheme://${base.host}:19130/running_analysis/api/ws';
      }
    }
    final baseUrl = API.baseUrl;
    return '${baseUrl.replaceFirst('https://', 'wss://').replaceFirst('http://', 'ws://')}/ws';
  }

  void _connect() {
    _channel?.sink.close();
    final channel = _connectChannel(Uri.parse(_wsUrl));
    _channel = channel;
    _startHeartbeat();
    channel.stream.listen(
      _listen,
      onError: (Object error) => _onError(error, channel: channel),
      onDone: () => _onDone(channel),
    );
  }

  Future<bool> _send(
    RecordMessage msg, {
    bool reportError = true,
    bool connectIfNeeded = true,
  }) async {
    try {
      if (_channel == null) {
        // while rejoining, only the rejoin opens a connection (it also rejoins the room)
        if (!connectIfNeeded || state.isReconnecting) return false;
        _connect();
      }
      final channel = _channel;
      await channel?.ready;
      if (channel == null || !identical(channel, _channel)) return false;
      channel.sink.add(jsonEncode(msg.toJson()));
      return true;
    } catch (e) {
      if (reportError) _onError(e, channel: _channel);
      return false;
    }
  }

  @visibleForTesting
  void receive(String message) => _listen(message);

  void _listen(dynamic message) {
    _silentHeartbeats = 0;
    final json = jsonDecode(message);
    // a message a newer server sends that this App does not know
    if (!RecordMessageType.values.asNameMap().containsKey(json['type'])) return;
    final msg = RecordMessage.fromJson(json);

    final data = msg.data;
    switch (msg.type) {
      case RecordMessageType.roomStatus:
        _onRoomStatus(data);
      case RecordMessageType.startRecording:
        _onStartRecording(data);
      case RecordMessageType.stopRecording:
        _applyStop(data);
      case RecordMessageType.triggerQueueUpload:
        state = state.copyWith(pauseAutoUpload: false);
        uploadAllQueued();
      case RecordMessageType.uploadComplete:
        _onUploadComplete(data);
      case RecordMessageType.cameraFailed:
        _onCameraFailed(data);
      case RecordMessageType.controlRequest:
        state = state.copyWith(pendingControlRequestFrom: data['requesterId']);
      case RecordMessageType.controlGranted:
        _onControlGranted();
      case RecordMessageType.controlRevoked:
        _onControlRevoked();
      case RecordMessageType.controlRejected:
        state = state.copyWith(
          isWaitingForControlApproval: false,
          error: data['message'] ?? 'controlDenied',
        );
      case RecordMessageType.notifyNotReady:
        _onNotifyNotReady();
      case RecordMessageType.sync:
        _onClockProbeReply(data);
      case RecordMessageType.cameraPreview:
        _onCameraPreview(data);
      case RecordMessageType.levelAlert:
        _onLevelAlert(data);
      case RecordMessageType.kicked:
        _leaveBecause(data['message'] ?? 'kickedByHost');
      case RecordMessageType.roomClosed:
        // nobody recorded in the room for an hour: the server closed it and hangs up
        _leaveBecause('roomClosed');
      case RecordMessageType.error:
        _onServerError(data);
      default:
        break;
    }
  }

  /// The room as the server knows it: sent on joining and on every change in the room.
  void _onRoomStatus(Map<String, dynamic> data) {
    final before = state;
    final justConnected =
        before.status == RecordStatus.idle || before.status == RecordStatus.connecting;
    final arrived = justConnected || before.isReconnecting;
    _takeOverRoomStatus(data, justConnected: justConnected);

    // a record-only room needs no anchors: a camera may be ready now, or no longer
    if (state.recordOnly != before.recordOnly && state.myCameraIndex != null) {
      updateReadyStatus(state.cameraIsReady);
    }
    if (justConnected && state.pendingQueueCount > 0) _reportQueueToRoom();
    if (arrived) {
      _catchUpWithTake(data);
      _startStorageChecks();
    }
    if (state.isReconnecting) _onRejoined();
    if (justConnected) {
      _sendCameraSpecs();
      _clock.reset();
      _startClockSync();
    }
    _followHostFps(data['fps'], announce: !justConnected);
    if (before.pauseAutoUpload && !state.pauseAutoUpload) unawaited(_processUploadQueue());
    if (state.role == RecordRole.master) _rememberHostRoom();
    _watchForHost();
  }

  void _takeOverRoomStatus(Map<String, dynamic> data, {required bool justConnected}) {
    final expectedCount = (data['expectedCameraCount'] as int?) ?? state.expectedCameraCount;
    // A camera position beyond the room's camera count (e.g. camera 3 in a 2-camera room).
    final myIndex = state.myCameraIndex;
    final isInvalidCameraIndex =
        myIndex != null && expectedCount > 0 && (myIndex < 0 || myIndex >= expectedCount);
    // a running take keeps the mode it started with
    final isRecording = state.status == RecordStatus.recording;
    state = state.copyWith(
      status: justConnected ? RecordStatus.ready : null,
      roomId: data['roomId'],
      members: [for (final member in data['members'] as List) RecordMember.fromJson(member)],
      expectedCameraCount: expectedCount,
      clearMyCameraIndex: isInvalidCameraIndex,
      error: isInvalidCameraIndex ? 'invalidCameraPosition:$expectedCount' : null,
      slowNetworkMode: data['slowNetworkMode'],
      pauseAutoUpload: data['pauseAutoUpload'],
      recordOnly: isRecording ? null : data['recordOnly'] == true,
      // the room's 跳遠模式, known before the first take; a server that does not say keeps it
      isLongJump: isRecording ? null : data['isLongJump'],
      myMemberId: data['myMemberId'],
      takeResults: TakeResult.listFromJson(data['takeResults']),
    );
  }

  /// The host's FPS: cameras follow it before recording, so they open at the chosen rate. The
  /// camera switches by itself and keeps its anchor; [announce]: its user is told.
  void _followHostFps(dynamic roomFps, {required bool announce}) {
    if (roomFps is! int || state.role == RecordRole.master || roomFps == state.fps) return;
    setFps(roomFps);
    if (announce) {
      state = state.copyWith(fpsChangedNoticeTick: state.fpsChangedNoticeTick + 1);
    }
  }

  void _onStartRecording(Map<String, dynamic> data) {
    _scheduledStartTime = parseServerTime(data['scheduledStartTime']);
    _scheduledStopTime = null;
    state = state.copyWith(
      status: RecordStatus.recording,
      runnerId: data['runnerId'],
      runnerName: data['runnerName'],
      fps: data['fps'] ?? 60,
      note: data['note'] ?? '',
      isLongJump: data['isLongJump'] ?? false,
      recordOnly: data['recordOnly'],
      runningDirection: RunningDirection.normalize(data['runningDirection']),
      analysisMode: AnalysisMode.values.asNameMap()[data['analysisMode']],
      recordingSessionId: data['recordingSessionId'],
      recordedAt: DateTime.now(),
      clearSharedRunSessionId: true,
      isAllUploaded: false,
      // each camera keeps the angle it starts at: earlier moves no longer matter
      cameraLevelShifts: const {},
    );
  }

  void _onUploadComplete(Map<String, dynamic> data) {
    // another take's videos (an earlier take finishing during this one): nothing to do here
    if (data['runSessionId'] != state.recordingSessionId) return;
    final isAllUploaded = data['isAllUploaded'] == true;
    state = state.copyWith(
      sharedRunSessionId: data['runSessionId'],
      runnerId: data['runnerId'],
      isAllUploaded: isAllUploaded,
      status: isAllUploaded ? RecordStatus.ready : null,
    );
  }

  void _onControlGranted() {
    state = state.copyWith(
      role: RecordRole.master,
      hostGone: false,
      isWaitingForControlApproval: false,
      // the last take left the former host's mode here, which this phone may not offer
      analysisMode: _ref.read(localAnalysisFeatureEnabledProvider) ? null : AnalysisMode.server,
    );
  }

  void _onControlRevoked() {
    unawaited(LastHostRoomStore.clear());
    // a host that filmed nothing goes on watching the cameras (the server makes it a monitor)
    state = state.copyWith(
      role: state.myCameraIndex == null ? RecordRole.monitor : RecordRole.slave,
      isRecordingEnabled: false,
    );
  }

  /// The host tried to start recording; prompt this camera if it is not ready yet.
  void _onNotifyNotReady() {
    final isCamera = state.role == RecordRole.slave && state.myCameraIndex != null;
    if (!isCamera || state.cameraIsReady) return;
    state = state.copyWith(notReadyAlertTick: state.notReadyAlertTick + 1);
  }

  void _onLevelAlert(Map<String, dynamic> data) {
    // older Apps also alert between takes, while the cameras are being moved on purpose
    if (data['isRecording'] != true) return;
    final index = data['cameraIndex'];
    final cameraIndex = index is int ? index : null;
    final drift = (data['driftDegrees'] as num?)?.toDouble();
    state = state.copyWith(
      levelAlert: CameraLevelAlert(
        cameraIndex: cameraIndex,
        driftDegrees: drift,
        isRecording: true,
      ),
      cameraLevelShifts: cameraIndex != null && drift != null
          ? {...state.cameraLevelShifts, cameraIndex: drift}
          : null,
    );
  }

  /// The server ended this phone's stay in the room; [error] says why.
  void _leaveBecause(String error) {
    leaveRoom();
    state = state.copyWith(error: error);
  }

  void _onServerError(Map<String, dynamic> data) {
    if (state.isReconnecting && data['code'] == 'roomNotFound') {
      _onRoomGone();
      return;
    }
    state = state.copyWith(
      status: RecordStatus.idle,
      isReconnecting: false,
      error: data['message'],
      clearRoomId: true,
      clearMembers: true,
    );
  }

  /// Ends this phone's part of a take with the room's stop: when to stop, how to upload, and which
  /// cameras have no video in it. A take the server stopped because its host was gone too long
  /// says so to everyone.
  void _applyStop(Map<String, dynamic> data, {bool keepForLater = false}) {
    final missing = [
      for (final index in data['missingCameraIndexes'] as List? ?? const []) (index as int) + 1,
    ];
    final notice = data['reason'] == 'masterLost'
        ? 'masterLost'
        : state.role.watchesCameras && missing.isNotEmpty
        ? '${state.recordOnly ? 'recordOnlyMissing' : 'missingCameras'}:${missing.join(',')}'
        : null;
    if (state.sittingOutTake) {
      state = state.copyWith(status: RecordStatus.ready, sittingOutTake: false, error: notice);
      return;
    }
    _scheduledStopTime = parseServerTime(data['scheduledStopTime']);
    _startClockSync(); // fresh estimate for the next recording
    final slowNetworkMode = data['slowNetworkMode'] ?? state.slowNetworkMode;
    // Without every camera's video the server does not analyse the take, so nobody waits for that
    // either: the videos are kept and queued as in slow-network mode. Queued, the camera view stops
    // recording and queues the video, and the room is free right away.
    // A record-only take is not analysed either: each camera keeps its video and the room is free.
    final queued =
        state.recordOnly ||
        ((slowNetworkMode || missing.isNotEmpty || keepForLater) &&
            state.analysisMode == AnalysisMode.server);
    state = state.copyWith(
      slowNetworkMode: slowNetworkMode,
      pauseAutoUpload: data['pauseAutoUpload'] ?? state.pauseAutoUpload,
      stoppedRecording: _snapshotOfRecording(),
      status: queued ? RecordStatus.ready : RecordStatus.uploading,
      isAllUploaded: false,
      queuedStopCount: queued ? state.queuedStopCount + 1 : state.queuedStopCount,
      stoppedTakeIncomplete: missing.isNotEmpty || keepForLater,
      stoppedTakeRecordOnly: state.recordOnly,
      error: notice,
    );
  }

  /// A camera has no video of a take, or could not upload it: the host is told (to record the take
  /// again), and phones waiting for that take to finish uploading stop waiting. Their own videos
  /// keep uploading.
  void _onCameraFailed(Map<String, dynamic> data) {
    final session = data['recordingSessionId'];
    final cameraIndex = data['cameraIndex'];
    final waiting =
        state.status == RecordStatus.uploading && state.stoppedRecording?.runSessionId == session;
    final notice = state.role.watchesCameras && cameraIndex is int
        ? 'cameraFailed:${cameraIndex + 1}:${data['reason']}'
        : null;
    state = state.copyWith(status: waiting ? RecordStatus.ready : null, error: notice);
  }

  /// A room without a host for [hostGoneNoticeDelay] tells this phone, so that someone takes
  /// control; a host coming back (or this phone taking control) ends it.
  void _watchForHost() {
    bool hostHere() =>
        state.role == RecordRole.master || state.members.any((member) => member.isMaster);
    if (hostHere()) {
      _hostGoneTimer?.cancel();
      _hostGoneTimer = null;
      if (state.hostGone) state = state.copyWith(hostGone: false);
      return;
    }
    _hostGoneTimer ??= Timer(hostGoneNoticeDelay, () {
      _hostGoneTimer = null;
      if (mounted && state.roomId != null && !hostHere()) {
        state = state.copyWith(hostGone: true);
      }
    });
  }

  /// Catches up with the room on (re)joining it: a take that ended meanwhile is stopped (right
  /// away when the server restarted and has no stop), a running take is sat out, and a stop this
  /// host pressed while away is sent again.
  void _catchUpWithTake(Map<String, dynamic> data) {
    final roomRecording = data['recordingStatus'];
    if (roomRecording == 'idle' && state.status == RecordStatus.recording) {
      _applyStop(Map<String, dynamic>.from(data['lastStop'] as Map? ?? const {}));
    } else if (roomRecording == 'recording') {
      _arriveDuringTake((data['recording'] as Map?)?['recordingSessionId']);
    }
  }

  void _arriveDuringTake(String? session) {
    if (state.role == RecordRole.monitor) {
      // films nothing: it just follows the room's take
      state = state.copyWith(status: RecordStatus.recording, recordingSessionId: session);
      return;
    }
    final recordsAnotherTake =
        state.status == RecordStatus.recording &&
        !state.sittingOutTake &&
        state.recordingSessionId != session;
    // still recording a take the room stopped while this phone was away (and has started the
    // next one since): that take's video ends now and is kept for upload; this take is sat out
    if (recordsAnotherTake) _applyStop(const {}, keepForLater: true);
    if (state.status != RecordStatus.recording) {
      state = state.copyWith(
        status: RecordStatus.recording,
        sittingOutTake: true,
        recordingSessionId: session,
      );
    } else if (_stopPendingFor != null && _stopPendingFor == session) {
      stopRecording();
    }
  }

  /// The room is gone while rejoining it (the server restarted): the host opens it again under the
  /// same number, and the cameras keep rejoining until it is back.
  void _onRoomGone() {
    if (state.role != RecordRole.master) {
      _channel?.sink.close();
      _rejoinAfterDrop();
      return;
    }
    _recreatedRoomSettings = (
      slowNetworkMode: state.slowNetworkMode,
      pauseAutoUpload: state.pauseAutoUpload,
    );
    _send(_createRoomMessage(roomId: state.roomId));
  }

  void _startStorageChecks() {
    unawaited(_checkFreeStorage());
    _storageTimer ??= Timer.periodic(_storageCheckInterval, (_) => _checkFreeStorage());
  }

  /// Reads how much space a camera's phone has left, to warn whoever holds it. The number stays on
  /// this phone: Apple lets an App read it only if neither it nor anything derived from it is sent
  /// away (ios/Runner/PrivacyInfo.xcprivacy). Out of the room (left, removed, gave up rejoining)
  /// the checks end.
  Future<void> _checkFreeStorage() async {
    if (state.roomId == null) {
      _storageTimer?.cancel();
      _storageTimer = null;
      return;
    }
    if (state.myCameraIndex == null) return;
    final free = await _readFreeStorage();
    if (free == null || !mounted || state.roomId == null) return;
    state = state.copyWith(myFreeStorageBytes: free);
  }

  void _rememberHostRoom() {
    final roomId = state.roomId;
    if (roomId == null) return;
    unawaited(
      LastHostRoomStore.save(
        LastHostRoom(
          roomId: roomId,
          expectedCameraCount: state.expectedCameraCount,
          deviceId: _deviceId,
        ),
      ),
    );
  }

  /// The record page opened outside a room: a host whose App closed or crashed within the last
  /// hour goes back to the room it was hosting. Not in a browser, where tabs share what is stored.
  Future<void> resumeLastHostRoom() async {
    if (kIsWeb || state.status != RecordStatus.idle) return;
    final room = await LastHostRoomStore.load();
    if (room == null || !mounted || state.status != RecordStatus.idle) return;
    _deviceId = room.deviceId;
    state = state.copyWith(
      status: RecordStatus.ready,
      role: RecordRole.master,
      roomId: room.roomId,
      expectedCameraCount: room.expectedCameraCount,
    );
    _rejoinAfterDrop();
  }

  void _onError(Object error, {WebSocketChannel? channel}) {
    if (channel != null && !identical(_channel, channel)) return;
    if (_rejoinAfterDrop()) return;
    _channel = null;
    state = state.copyWith(
      status: RecordStatus.idle,
      error: '連線錯誤: $error',
      clearRoomId: true,
      clearMembers: true,
    );
  }

  void _onDone(WebSocketChannel channel) {
    if (!identical(_channel, channel)) return;
    if (_rejoinAfterDrop()) return;
    _channel = null;
    if (state.isAllUploaded) return;
    if (state.status != RecordStatus.idle) {
      state = state.copyWith(
        status: RecordStatus.idle,
        error: '連線已斷開',
        clearRoomId: true,
        clearMembers: true,
      );
    }
  }

  /// This phone's estimate of the server's current time.
  DateTime serverNow() => _clock.serverNow(DateTime.now());

  /// Round trip (ms) of the clock probe in use: the server clock is known to within half of it.
  /// Null before the first reply.
  int? get clockRttMs => _clock.rttMs;

  /// When the server scheduled the current recording to start / stop (server clock); null if it
  /// sent none.
  DateTime? get scheduledStartTime => _scheduledStartTime;
  DateTime? get scheduledStopTime => _scheduledStopTime;

  /// Waits for the start time the server gave every phone, so all cameras begin together.
  Future<void> waitForScheduledStart({required bool Function() isCancelled}) => waitUntilServerTime(
    target: _scheduledStartTime,
    serverNow: serverNow,
    isCancelled: isCancelled,
  );

  /// Waits for the stop time the server gave every phone, so all cameras end together.
  Future<void> waitForScheduledStop({required bool Function() isCancelled}) => waitUntilServerTime(
    target: _scheduledStopTime,
    serverNow: serverNow,
    isCancelled: isCancelled,
  );

  /// How many milliseconds the server clock is past [scheduled] (negative: early).
  int? msLate(DateTime? scheduled) =>
      scheduled == null ? null : serverNow().difference(scheduled).inMilliseconds;

  /// Tells the server how late this camera actually started and stopped against the room's
  /// scheduled times, why it has no video when [failure] is set, and how level the camera stood
  /// during the take ([takeLevel]). The server logs it and keeps it in its record_sync_report table.
  void reportSyncTiming({
    int? startLateMs,
    int? startCallMs,
    int? stopLateMs,
    RecordingFailure? failure,
    TakeLevel? takeLevel,
  }) {
    _send(
      RecordMessage(
        type: RecordMessageType.syncReport,
        data: {
          'recordingSessionId': state.recordingSessionId,
          'scheduledStartTime': _scheduledStartTime?.toIso8601String(),
          'scheduledStopTime': _scheduledStopTime?.toIso8601String(),
          'startLateMs': startLateMs,
          'stopLateMs': stopLateMs,
          'startCallMs': startCallMs,
          'clockRttMs': _clock.rttMs,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
          'failureReason': failure?.name,
          ...syncReportLevelFields(takeLevel),
        },
      ),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  /// A round of clock probes; each reply sends the next one (see _onClockProbeReply).
  void _startClockSync() {
    _clock.beginRound();
    _clockProbesLeft = _clockProbesPerRound;
    _sendClockProbe();
  }

  void _sendClockProbe() {
    _clockProbesLeft--;
    _send(
      RecordMessage(
        type: RecordMessageType.sync,
        data: {'clientSendTime': DateTime.now().toUtc().toIso8601String()},
      ),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  void _onClockProbeReply(Map<String, dynamic> data) {
    final receivedAt = DateTime.now().toUtc();
    final sentAt = parseServerTime(data['clientSendTime']);
    final serverTime = parseServerTime(data['serverTime']);
    if (sentAt == null || serverTime == null) return;
    _clock.addSample(clientSend: sentAt, serverTime: serverTime, clientReceive: receivedAt);
    if (_clockProbesLeft > 0) _sendClockProbe();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _silentHeartbeats = 0;
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) => _onHeartbeat());
  }

  void _onHeartbeat() {
    final channel = _channel;
    if (channel == null) return;
    if (++_silentHeartbeats >= _silentHeartbeatsBeforeDrop) {
      _heartbeatTimer?.cancel();
      channel.sink.close();
      _onDone(channel);
      return;
    }
    _send(
      RecordMessage(type: RecordMessageType.ping, data: {}),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  /// In a room, a dropped connection keeps the room on screen and rejoins it; returns false when
  /// this phone was not in a room yet (the caller then reports the error as before).
  bool _rejoinAfterDrop() {
    final inRoom =
        state.roomId != null &&
        const {
          RecordStatus.ready,
          RecordStatus.recording,
          RecordStatus.uploading,
        }.contains(state.status);
    if (!inRoom) return false;
    _channel = null;
    _heartbeatTimer?.cancel();
    if (!state.isReconnecting) {
      _rejoinAttempts = 0;
      _rejoinWaited = Duration.zero;
      state = state.copyWith(isReconnecting: true);
    }
    _scheduleRejoin();
    return true;
  }

  /// Waits 1, 2, 3, 4, then 5 s between attempts; gives up after [_rejoinGiveUpAfter].
  void _scheduleRejoin() {
    _rejoinTimer?.cancel();
    if (_rejoinWaited >= _rejoinGiveUpAfter) {
      _giveUpRejoining();
      return;
    }
    final delay = Duration(seconds: min(++_rejoinAttempts, _maxRejoinDelaySeconds));
    _rejoinWaited += delay;
    _rejoinTimer = Timer(delay, _rejoin);
  }

  void _rejoin() {
    final roomId = state.roomId;
    if (!state.isReconnecting || roomId == null) return;
    _connect();
    _send(
      RecordMessage(
        type: RecordMessageType.joinRoom,
        data: {
          'roomId': roomId,
          'cameraIndex': state.myCameraIndex,
          'isMaster': state.role == RecordRole.master,
          if (state.role == RecordRole.monitor) 'isMonitor': true,
          'deviceId': _deviceId,
          'deviceName': _deviceName,
          'isRecording': state.status == RecordStatus.recording && !state.sittingOutTake,
          'recordingSessionId': state.recordingSessionId,
        },
      ),
    );
    final failure = _unsentFailure;
    if (failure != null && failure.session == state.recordingSessionId) {
      _reportFailureToRoom(failure.reason);
    }
  }

  /// Back in the room: the server has a fresh entry for this phone, so tell it again what it knew.
  void _onRejoined() {
    _stopRejoining();
    final me = state.members.where((member) => member.id == state.myMemberId).firstOrNull;
    state = state.copyWith(
      isReconnecting: false,
      // a host gets its role back unless another phone took control meanwhile
      role: me == null
          ? state.role
          : me.isMaster
          ? RecordRole.master
          : me.isMonitor
          ? RecordRole.monitor
          : RecordRole.slave,
    );
    _restoreRecreatedRoom();
    _clock.reset();
    _startClockSync();
    _sendCameraSpecs();
    if (state.pendingQueueCount > 0) _reportQueueToRoom();
    if (state.myCameraIndex != null) updateReadyStatus(state.cameraIsReady);
    if (state.anchorMovedDegrees != null) _sendAnchorShift();
    _sendTakeoffLineLock();
  }

  /// A room opened again starts with the server's defaults: give it this host's settings back.
  void _restoreRecreatedRoom() {
    final recreated = _recreatedRoomSettings;
    if (recreated == null) return;
    _recreatedRoomSettings = null;
    if (recreated.slowNetworkMode) {
      setSlowNetworkMode(slowNetworkMode: true, pauseAutoUpload: recreated.pauseAutoUpload);
    }
    if (state.myCameraIndex != null) _sendHostCamera(state.myCameraIndex);
  }

  void _giveUpRejoining() {
    _stopRejoining();
    unawaited(LastHostRoomStore.clear());
    state = state.copyWith(
      status: RecordStatus.idle,
      isReconnecting: false,
      error: '連線中斷太久，已離開房間，請重新加入。',
      clearRoomId: true,
      clearMembers: true,
    );
  }

  void _stopRejoining() {
    _rejoinTimer?.cancel();
    _rejoinTimer = null;
  }

  void createRoom(int expectedCameraCount) {
    state = state.copyWith(
      status: RecordStatus.connecting,
      role: RecordRole.master,
      expectedCameraCount: expectedCameraCount,
      myCameraIndex: state.isRecordingEnabled ? state.myCameraIndex : null,
      clearSharedRunSessionId: true,
      clearRoomId: true,
      clearMembers: true,
    );
    _connect();
    _send(_createRoomMessage());
  }

  /// [roomId]: the host's room number, when it opens its room again after a server restart.
  RecordMessage _createRoomMessage({String? roomId}) => RecordMessage(
    type: RecordMessageType.createRoom,
    data: {
      'expectedCameraCount': state.expectedCameraCount,
      'fps': state.fps,
      'isLongJump': state.isLongJump,
      // lets phones on the same account find this room in their list of open rooms
      'token': _ref.read(authProvider).token,
      'deviceId': _deviceId,
      'deviceName': _deviceName,
      if (roomId != null) 'roomId': roomId,
    },
  );

  void toggleMasterRecording(bool enabled, [int? index]) {
    state = state.copyWith(
      isRecordingEnabled: enabled,
      myCameraIndex: enabled ? index : null,
      clearMyCameraIndex: !enabled,
    );

    if (state.status == RecordStatus.ready) {
      // 1. 回報加入/離開為相機身分
      _sendHostCamera(enabled ? index : null);

      // 2. 同步 Ready 狀態（必須同時橫放且已標註錨點才算 Ready；不當相機時視為 Ready）
      updateReadyStatus(enabled ? state.cameraIsReady : true);

      // 3. 開始當相機：馬上看這台手機的剩餘空間，不等下一次每分鐘的檢查
      if (enabled) unawaited(_checkFreeStorage());
    }
  }

  /// Tells the room which camera this host films as (null: none).
  void _sendHostCamera(int? cameraIndex) {
    _send(
      RecordMessage(
        type: RecordMessageType.joinRoom,
        data: {
          'roomId': state.roomId,
          'cameraIndex': cameraIndex,
          'isMaster': true,
          'deviceName': _deviceName,
        },
      ),
    );
  }

  /// The pit camera's last locked take-off line, with the room and anchor points it was locked
  /// on: anchors confirmed again unchanged (after the phone was moved) get it back.
  ({String? roomId, List<AnchorPoint> points, TakeoffBoardLine line})? _lastTakeoffLine;

  /// Sets the anchor calibration result and re-evaluates ready status.
  void setAnchor(AnchorResult? anchor) {
    state = state.copyWith(anchorResult: _withKeptTakeoffLine(anchor), clearAnchor: anchor == null);
    // anchors set again fit the picture as it is now
    reportAnchorMoved(null);
    // Re-send ready status if we now have (or lost) the anchor
    if (state.myCameraIndex != null) updateReadyStatus(state.cameraIsReady);
  }

  void setTakeoffBoardLine(TakeoffBoardLine? line) {
    final anchor = state.anchorResult;
    if (anchor == null ||
        !state.isLongJump ||
        state.status == RecordStatus.recording ||
        state.status == RecordStatus.uploading) {
      return;
    }
    state = state.copyWith(anchorResult: anchor.withTakeoffLine(line));
    _lastTakeoffLine = line == null
        ? null
        : (roomId: state.roomId, points: anchor.points, line: line);
  }

  /// [anchor] with the last locked take-off line when it has none and its points are the ones
  /// that line was locked on, in this room: the frame still fits, so the board has not moved.
  AnchorResult? _withKeptTakeoffLine(AnchorResult? anchor) {
    final kept = _lastTakeoffLine;
    if (anchor == null || anchor.takeoffLine != null || kept == null) return anchor;
    if (kept.roomId != state.roomId || !listEquals(kept.points, anchor.points)) return anchor;
    return anchor.withTakeoffLine(kept.line);
  }

  /// What this phone tells its room about the take-off line: locked or not when it is the long
  /// jump's pit camera, null (nothing to ask about) when it is any other camera.
  static bool? _takeoffLineReport(RecordState s) =>
      isLongJumpPitCamera(
        isLongJump: s.isLongJump,
        cameraIndex: s.myCameraIndex,
        cameraCount: s.expectedCameraCount,
      )
      ? s.anchorResult?.takeoffLine != null
      : null;

  /// The state the take-off line report was last checked on.
  late RecordState _checkedState;

  /// Called on every state change (see the constructor): a room status says what the server holds
  /// for this phone (a position change clears that there, and a message can be lost on a
  /// reconnect), so a report that differs is sent again; between room statuses, only a report
  /// that changed is sent. It must not set the state: the page's listeners run after it.
  void _keepTakeoffLineReported(RecordState now) {
    final before = _checkedState;
    _checkedState = now;
    if (now.roomId == null) return;
    final report = _takeoffLineReport(now);
    final held = identical(before.members, now.members)
        ? (now.roomId == before.roomId ? _takeoffLineReport(before) : null)
        : now.members.where((m) => m.id == now.myMemberId).firstOrNull?.takeoffLineLocked;
    if (report != held) _sendTakeoffLineLock();
  }

  /// The long jump's pit camera tells the room whether its take-off line is locked: the host is
  /// asked before a take without one. Other cameras send null, so a phone that stopped being the
  /// pit camera clears what it said.
  void _sendTakeoffLineLock() {
    if (state.roomId == null) return;
    final locked = _takeoffLineReport(state);
    _send(
      RecordMessage(type: RecordMessageType.takeoffLineLock, data: {'locked': locked}),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  /// 更新本機端的物理轉向狀態，並視情況向後端同步
  void updatePhysicallyReady(bool isReady) {
    if (state.isPhysicallyReady == isReady) return;

    state = state.copyWith(isPhysicallyReady: isReady);

    // 只有在已分配相機編號（正式參與錄影）時才需要發送給後端
    // 同時必須錨點也設定完畢，才算真正 Ready
    if (state.myCameraIndex != null) updateReadyStatus(state.cameraIsReady);
  }

  void joinRoom(String roomId, int cameraIndex) {
    state = state.copyWith(
      status: RecordStatus.connecting,
      role: RecordRole.slave,
      roomId: roomId,
      myCameraIndex: cameraIndex,
      clearSharedRunSessionId: true,
      clearMembers: true,
    );
    _connect();
    final msg = RecordMessage(
      type: RecordMessageType.joinRoom,
      data: {
        'roomId': roomId,
        'cameraIndex': cameraIndex,
        'deviceId': _deviceId,
        'deviceName': _deviceName,
      },
    );
    _send(msg);
  }

  /// Joins [roomId] only to watch its cameras: no camera position, nothing filmed (a tablet beside
  /// the runway, say). It can still ask for control.
  void joinRoomAsMonitor(String roomId) {
    state = state.copyWith(
      status: RecordStatus.connecting,
      role: RecordRole.monitor,
      roomId: roomId,
      clearMyCameraIndex: true,
      isRecordingEnabled: false,
      clearSharedRunSessionId: true,
      clearMembers: true,
    );
    _connect();
    _send(
      RecordMessage(
        type: RecordMessageType.joinRoom,
        data: {
          'roomId': roomId,
          'cameraIndex': null,
          'isMonitor': true,
          'deviceId': _deviceId,
          'deviceName': _deviceName,
        },
      ),
    );
  }

  void setRunnerSource(RunnerSource source) {
    state = state.copyWith(runnerSource: source);
  }

  void setRunner(String? id, [String? name]) {
    state = state.copyWith(runnerId: id, runnerName: name);
  }

  Future<String> addRunner(String name) async {
    final runnerInfo = await _ref.read(uploadRunnerListProvider.notifier).addRunner(name);
    state = state.copyWith(
      runnerId: runnerInfo.id,
      runnerName: name,
      runnerSource: RunnerSource.select,
    );
    return runnerInfo.id;
  }

  void setFps(int fps) {
    if (state.fps == fps) return;
    // The anchor is kept: at the same resolution (1080p in the app) the frame does not move.
    state = state.copyWith(fps: fps);
    if (state.role == RecordRole.master && state.roomId != null) {
      _send(RecordMessage(type: RecordMessageType.setFps, data: {'fps': fps}));
    }
  }

  void setNote(String note) {
    state = state.copyWith(note: note);
  }

  /// Host only, not during a take: 跳遠模式 for the whole room (the server tells every phone, so
  /// the pit camera knows before the first take). Before a room it is what the room opens with.
  void setLongJump(bool isLongJump) {
    if (state.roomId != null &&
        (state.role != RecordRole.master || state.status == RecordStatus.recording)) {
      return;
    }
    state = state.copyWith(isLongJump: isLongJump);
    if (state.roomId == null) return;
    _send(RecordMessage(type: RecordMessageType.setLongJump, data: {'isLongJump': isLongJump}));
  }

  void setRunningDirection(String runningDirection) {
    state = state.copyWith(runningDirection: RunningDirection.normalize(runningDirection));
  }

  /// Remembers this camera's zoom (see [RecordState.cameraZoom]).
  void setCameraZoom(double zoom) {
    state = state.copyWith(cameraZoom: zoom);
  }

  void invalidateCameraCalibration() {
    if (state.anchorResult == null) return;
    setAnchor(null);
  }

  /// This camera's part of the take failed ([message] for its user). With a [failure] the room is
  /// told too, so the host is not left waiting for a video that will not come.
  void reportRecordingFailure(String message, {RecordingFailure? failure}) {
    if (_hasLeftRoom) {
      state = state.copyWith(error: message); // there is no room to be ready in, or to tell
      return;
    }
    _activeLocalRequestId = null;
    state = state.copyWith(status: RecordStatus.ready, isAllUploaded: false, error: message);
    if (failure != null && state.analysisMode == AnalysisMode.server) {
      _reportFailureToRoom(failure);
    }
  }

  bool get _hasLeftRoom => state.status == RecordStatus.idle;

  /// A take's video could not be kept in the upload queue: says where it is instead.
  void reportVideoBackup(PhotosBackupResult backup) =>
      state = state.copyWith(error: 'videoBackup:${backup.name}');

  /// The last failure sent while the connection may be gone: sent again on rejoining (the server
  /// ignores a repeat).
  ({String? session, RecordingFailure reason})? _unsentFailure;

  void _reportFailureToRoom(RecordingFailure failure) {
    _unsentFailure = (session: state.recordingSessionId, reason: failure);
    reportSyncTiming(failure: failure);
  }

  /// The host stops waiting for this take's uploads (a camera dropped out mid-upload): the room can
  /// record again while the videos keep uploading in the background.
  void stopWaitingForUploads() {
    if (state.status != RecordStatus.uploading || state.analysisMode != AnalysisMode.server) return;
    state = state.copyWith(status: RecordStatus.ready);
  }

  void setAnalysisMode(AnalysisMode mode) {
    if (mode == AnalysisMode.compare) {
      throw ArgumentError.value(mode, 'mode', 'Live recording does not support Compare mode.');
    }
    if (mode == AnalysisMode.local && state.expectedCameraCount != 1) {
      throw StateError('Local recording currently supports exactly one camera.');
    }
    state = state.copyWith(analysisMode: mode);
  }

  void startRecording() {
    if (state.role != RecordRole.master) return;
    if (state.recordOnly) {
      _sendStart();
      return;
    }
    if (!state.analysisMode.canAnalyze(isLongJump: state.isLongJump)) {
      state = state.copyWith(error: 'longJumpServerOnly');
      return;
    }
    if (state.analysisMode == AnalysisMode.local) {
      final recordingMembers = state.members.where((member) => member.cameraIndex != null).toList();
      if (state.expectedCameraCount != 1 ||
          state.myCameraIndex != 0 ||
          recordingMembers.length != 1) {
        state = state.copyWith(error: 'Local 現場錄影只支援主控 iPhone 作為唯一的相機 1。');
        return;
      }
    }
    _sendStart();
  }

  void _sendStart() {
    final msg = RecordMessage(
      type: RecordMessageType.startRecording,
      data: {
        'runnerId': state.runnerId,
        'runnerName': state.runnerName,
        'fps': state.fps,
        'note': state.note,
        'isLongJump': state.isLongJump,
        'runningDirection': state.runningDirection,
        'analysisMode': state.analysisMode.name,
      },
    );
    _send(msg);
  }

  void stopRecording() {
    if (state.role != RecordRole.master) return;
    _stopPendingFor = state.recordingSessionId;
    final msg = RecordMessage(type: RecordMessageType.stopRecording, data: {});
    _send(msg);
  }

  void notifyUploadComplete(String runSessionId, {String? runnerId, bool isAllUploaded = false}) {
    final msg = RecordMessage(
      type: RecordMessageType.uploadComplete,
      data: {
        'runSessionId': runSessionId,
        if (runnerId != null) 'runnerId': runnerId,
        'isAllUploaded': isAllUploaded,
      },
    );
    _send(msg);
  }

  Future<void> analyzeRecordedVideoLocally(String videoPath, {DateTime? recordedAt}) async {
    final requestId = generateUuidV4();
    final request = buildRecordedLocalAnalysisRequest(
      state: state,
      videoPath: videoPath,
      recordedAt: recordedAt ?? DateTime.now(),
    ).withRunIdentifiers(requestId: requestId);
    _activeLocalRequestId = requestId;
    state = state.copyWith(status: RecordStatus.uploading, isAllUploaded: false);
    try {
      await _ref.read(analysisRunControllerProvider.notifier).start(AnalysisMode.local, request);
    } catch (_) {
      _activeLocalRequestId = null;
      state = state.copyWith(status: RecordStatus.ready, isAllUploaded: false);
      rethrow;
    }
  }

  Future<void> retryLocalAnalysis() async {
    if (state.analysisMode != AnalysisMode.local) return;
    state = state.copyWith(status: RecordStatus.uploading, isAllUploaded: false);
    await _ref.read(analysisRunControllerProvider.notifier).retryFailedSide();
  }

  Future<void> cancelLocalAnalysis() async {
    await _ref.read(analysisRunControllerProvider.notifier).cancel();
    _activeLocalRequestId = null;
    state = state.copyWith(status: RecordStatus.ready, isAllUploaded: false);
  }

  void _onAnalysisRunChanged(AnalysisRunState? previous, AnalysisRunState next) {
    final requestId = next.lastRequest?.requestId;
    if (_activeLocalRequestId == null || requestId != _activeLocalRequestId) return;
    if (previous?.local.outcome == next.local.outcome) return;

    switch (next.local.outcome) {
      case RunOutcome.succeeded:
        final runSessionId = next.local.runSessionId;
        if (runSessionId == null) {
          state = state.copyWith(status: RecordStatus.ready, error: 'Local 分析完成，但沒有取得 RunSession。');
          return;
        }
        final runnerId = state.runnerId;
        _activeLocalRequestId = null;
        state = localRecordingCompletedState(state, runSessionId: runSessionId);
        unawaited(
          _send(
            RecordMessage(
              type: RecordMessageType.uploadComplete,
              data: {
                'runSessionId': runSessionId,
                if (runnerId != null) 'runnerId': runnerId,
                'isAllUploaded': true,
              },
            ),
            reportError: false,
            connectIfNeeded: false,
          ),
        );
      case RunOutcome.failed:
        state = state.copyWith(
          status: RecordStatus.ready,
          isAllUploaded: false,
          error: next.local.lastEvent?.message ?? 'Local 分析失敗，請重試。',
        );
      case RunOutcome.cancelled:
        _activeLocalRequestId = null;
        state = state.copyWith(status: RecordStatus.ready, isAllUploaded: false);
      case RunOutcome.idle:
      case RunOutcome.running:
        break;
    }
  }

  // ── Slow-network mode and the upload queue ─────────────────────────────

  RecordingSnapshot _snapshotOfRecording() => RecordingSnapshot(
    runSessionId: state.recordingSessionId,
    runnerId: state.runnerId,
    runnerName: state.runnerName,
    recordedAt: state.recordedAt ?? DateTime.now(),
    cameraIndex: state.myCameraIndex ?? 0,
    cameraCount: state.expectedCameraCount > 0 ? state.expectedCameraCount : 1,
    fps: state.fps,
    note: state.note,
    isLongJump: state.isLongJump,
    runningDirection: state.runningDirection,
    anchors: state.anchorResult,
  );

  /// Master only: slow-network mode and pausing the automatic upload apply to the whole room.
  void setSlowNetworkMode({bool? slowNetworkMode, bool? pauseAutoUpload}) {
    if (state.role != RecordRole.master) return;
    final slow = slowNetworkMode ?? state.slowNetworkMode;
    final pause = slow && (pauseAutoUpload ?? state.pauseAutoUpload);
    final wasPaused = state.pauseAutoUpload;
    state = state.copyWith(slowNetworkMode: slow, pauseAutoUpload: pause);
    _send(
      RecordMessage(
        type: RecordMessageType.setSlowNetworkMode,
        data: {'slowNetworkMode': slow, 'pauseAutoUpload': pause},
      ),
    );
    if (wasPaused && !pause) unawaited(_processUploadQueue());
  }

  /// Host only, not during a take: 純錄影 for the whole room (the server tells every phone).
  void setRecordOnly(bool recordOnly) {
    if (state.role != RecordRole.master || state.status == RecordStatus.recording) return;
    state = state.copyWith(recordOnly: recordOnly);
    _send(RecordMessage(type: RecordMessageType.setRecordOnly, data: {'recordOnly': recordOnly}));
  }

  /// Master only: every device starts uploading its queue now (and the room is unpaused).
  void triggerRoomQueueUpload() {
    if (state.role != RecordRole.master) return;
    _send(RecordMessage(type: RecordMessageType.triggerQueueUpload, data: {}));
    state = state.copyWith(pauseAutoUpload: false);
    uploadAllQueued();
  }

  /// Puts a recorded video in this device's queue and keeps it on the device until it is uploaded.
  /// With [uploadNow] it is uploaded right away (even if the room is paused) and the result says
  /// whether that worked; otherwise it waits its turn behind the queue. With [liveUpload] most of
  /// the video is on the server already.
  Future<bool> queueRecording(
    UploadVideoFile video,
    RecordingSnapshot snapshot, {
    bool uploadNow = false,
    LiveUpload? liveUpload,
  }) async {
    var item = PendingVideoUpload(
      id: '${DateTime.now().microsecondsSinceEpoch}_cam${snapshot.cameraIndex + 1}',
      snapshot: snapshot,
      bytes: video.bytes,
      path: video.path,
      sizeInBytes: video.length,
      filename: video.filename,
      mimeType: video.mimeType,
    );
    try {
      item = await _queueStore.save(item);
      reportVideoSaved(snapshot.runSessionId, savedTo: 'queue', sizeBytes: video.length);
    } catch (e) {
      if (kDebugMode) print('無法把影片存到本機佇列: $e');
      unawaited(_backUpUnstored(video)); // the upload goes on, but closing the App would lose it
    }
    // No await between adding the item and starting its upload, or the queue worker could take it.
    _setQueue([...state.uploadQueue.where((i) => i.id != item.id), item]);
    if (uploadNow) return _uploadQueueItem(item.id, liveUpload: liveUpload);
    unawaited(_processUploadQueue());
    return true;
  }

  Future<void> _backUpUnstored(UploadVideoFile video) async {
    final path = video.path;
    if (path == null) return; // on the web, which has no Photos
    final backup = await photosBackup.save(path);
    if (mounted) reportVideoBackup(backup);
  }

  /// Uploads everything still waiting, including failed videos, even while the room is paused.
  void uploadAllQueued() {
    _setQueue([
      for (final item in state.uploadQueue)
        item.status == PendingUploadStatus.failed
            ? item.copyWith(status: PendingUploadStatus.queued)
            : item,
    ]);
    unawaited(_processUploadQueue(evenIfPaused: true));
  }

  Future<void> uploadQueueItem(String id) => _uploadQueueItem(id);

  Future<void> removeQueueItem(String id) async {
    _setQueue(state.uploadQueue.where((item) => item.id != id).toList());
    await _deleteStored(id);
  }

  void clearCompletedQueueItems() {
    _setQueue(state.uploadQueue.where((item) => item.isPending).toList());
  }

  Future<void> _restoreUploadQueue() async {
    final List<PendingVideoUpload> stored;
    try {
      stored = await _queueStore.loadAll();
    } catch (e) {
      if (kDebugMode) print('無法讀取本機待上傳佇列: $e');
      return;
    }
    if (!mounted || stored.isEmpty) return;
    final known = state.uploadQueue.map((item) => item.id).toSet();
    _setQueue([...stored.where((item) => !known.contains(item.id)), ...state.uploadQueue]);
    unawaited(_processUploadQueue());
  }

  Future<void> _processUploadQueue({bool evenIfPaused = false}) async {
    if (_isQueueWorkerRunning) return;
    _isQueueWorkerRunning = true;
    try {
      while (mounted && (evenIfPaused || !state.pauseAutoUpload)) {
        // Do not compete with a recording for bandwidth; carry on once it stops.
        if (state.status == RecordStatus.recording) {
          await Future<void>.delayed(const Duration(seconds: 1));
          continue;
        }
        final next = state.uploadQueue.where((item) => item.status == PendingUploadStatus.queued);
        if (next.isEmpty) break;
        await _uploadQueueItem(next.first.id);
      }
    } finally {
      _isQueueWorkerRunning = false;
    }
  }

  Future<bool> _uploadQueueItem(String id, {LiveUpload? liveUpload}) async {
    final item = state.uploadQueue.where((i) => i.id == id).firstOrNull;
    if (item == null ||
        item.status == PendingUploadStatus.uploading ||
        item.status == PendingUploadStatus.completed) {
      return item?.status == PendingUploadStatus.completed;
    }
    _replaceQueueItem(item.copyWith(status: PendingUploadStatus.uploading));
    final snap = item.snapshot;
    try {
      final runnerId = snap.runnerId;
      if (runnerId == null) throw StateError('這支影片沒有選手資料，無法上傳');
      final backend = _ref.read(backendProvider);
      final tempVideoId =
          await liveUpload?.finish(snap.cameraIndex) ??
          await backend.uploadVideo(snap.cameraIndex, item.videoFile);
      final status = await backend.uploadSeperatelyNew(
        NewRunSession(
          id: snap.runSessionId,
          runnerId: runnerId,
          date: snap.recordedAt,
          cameraCount: snap.cameraCount,
          fps: snap.fps,
          note: snap.note,
          isLongJump: snap.isLongJump,
          runningDirection: snap.runningDirection,
        ),
        CameraVideo(cameraIndex: snap.cameraIndex, tempVideoId: tempVideoId, anchors: snap.anchors),
      );
      if (!mounted) return true;
      _replaceQueueItem(item.uploaded());
      await _deleteStored(id);
      if (status.isAllUploaded) {
        _send(
          RecordMessage(
            type: RecordMessageType.uploadComplete,
            data: {
              'runSessionId': status.runSessionId,
              'runnerId': runnerId,
              'isAllUploaded': true,
            },
          ),
          reportError: false,
          connectIfNeeded: false,
        );
      }
      return true;
    } catch (e) {
      if (!mounted) return false;
      final failed = item.copyWith(status: PendingUploadStatus.failed, error: '$e');
      _replaceQueueItem(failed);
      try {
        await _queueStore.save(failed);
      } catch (_) {}
      return false;
    }
  }

  void _replaceQueueItem(PendingVideoUpload item) {
    _setQueue([for (final i in state.uploadQueue) i.id == item.id ? item : i]);
  }

  Future<void> _deleteStored(String id) async {
    try {
      await _queueStore.delete(id);
    } catch (e) {
      if (kDebugMode) print('無法刪除本機佇列影片: $e');
    }
  }

  void _setQueue(List<PendingVideoUpload> queue) {
    state = state.copyWith(uploadQueue: queue);
    _queueStore.warnBeforeLeaving(state.pendingQueueCount > 0);
    _reportQueueToRoom();
  }

  /// Tells the room how many videos this device still has to upload (shown to the master).
  void _reportQueueToRoom() {
    if (state.roomId == null) return;
    _send(
      RecordMessage(
        type: RecordMessageType.updateQueueStatus,
        data: {
          'pendingUploadCount': state.pendingQueueCount,
          'isUploading': state.isUploadingQueue,
        },
      ),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  void updateReadyStatus(bool isReady) {
    if (state.status != RecordStatus.ready) return;
    final msg = RecordMessage(type: RecordMessageType.updateReady, data: {'isReady': isReady});
    _send(msg);
  }

  /// This camera moved [degrees] since its anchors were set (null: it did not, or no longer): its
  /// own banner asks to check them, and the host and monitors see it on the camera's tile.
  void reportAnchorMoved(double? degrees) {
    if (degrees == state.anchorMovedDegrees) return;
    state = degrees == null
        ? state.copyWith(clearAnchorMoved: true)
        : state.copyWith(anchorMovedDegrees: degrees);
    _sendAnchorShift();
  }

  /// This camera's user checked the picture after it was moved: its anchors still fit.
  void confirmAnchorsStillFit() {
    state = state.copyWith(anchorConfirmTick: state.anchorConfirmTick + 1);
    reportAnchorMoved(null);
  }

  void _sendAnchorShift() {
    if (state.roomId == null || state.myCameraIndex == null) return;
    final degrees = state.anchorMovedDegrees;
    _send(
      RecordMessage(
        type: RecordMessageType.anchorShift,
        data: {'driftDegrees': degrees == null ? null : double.parse(degrees.toStringAsFixed(1))},
      ),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  /// This camera's video of take [sessionId] is kept on the phone ([savedTo]: queue, photos or
  /// download), [sizeBytes] large: the host sees that it really recorded.
  void reportVideoSaved(String? sessionId, {required String savedTo, int? sizeBytes}) {
    if (sessionId == null || state.roomId == null) return;
    _send(
      RecordMessage(
        type: RecordMessageType.videoSaved,
        data: {'recordingSessionId': sessionId, 'savedTo': savedTo, 'sizeBytes': sizeBytes},
      ),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  /// A camera shows the host what it sees (with its [level] when it has level sensors).
  void sendCameraPreview(String base64Image, {CameraLevelData? level}) {
    if (!sendsCameraPreview(state)) return;
    final msg = RecordMessage(
      type: RecordMessageType.cameraPreview,
      data: {
        'image': base64Image,
        if (level != null && level.isAvailable) ...{
          'levelRoll': level.roll,
          'levelPitch': level.pitch,
        },
      },
    );
    _send(msg, reportError: false, connectIfNeeded: false);
  }

  /// This camera was knocked or moved by [driftDegrees] during a take: the host and monitors are
  /// told. Between takes the cameras are being set up and moved on purpose: nothing is sent.
  void sendLevelAlert(double driftDegrees) {
    if (state.status != RecordStatus.recording || state.sittingOutTake) return;
    _send(
      RecordMessage(
        type: RecordMessageType.levelAlert,
        data: {'driftDegrees': double.parse(driftDegrees.toStringAsFixed(1)), 'isRecording': true},
      ),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  void _onCameraPreview(Map<String, dynamic> data) {
    final cameraIndex = data['cameraIndex'];
    final image = data['image'];
    if (cameraIndex is! int || image is! String || image.isEmpty) return;
    final frame = CameraPreviewFrame(
      jpeg: base64Decode(image),
      receivedAt: DateTime.now(),
      roll: (data['levelRoll'] as num?)?.toDouble(),
      pitch: (data['levelPitch'] as num?)?.toDouble(),
    );
    state = state.copyWith(cameraPreviews: {...state.cameraPreviews, cameraIndex: frame});
  }

  void requestControl() {
    state = state.copyWith(isWaitingForControlApproval: true);
    final msg = RecordMessage(type: RecordMessageType.requestControl, data: {});
    _send(msg);
  }

  void respondControlRequest(String requesterId, bool agree) {
    state = state.copyWith(clearPendingControlRequest: true);
    final msg = RecordMessage(
      type: RecordMessageType.respondControlRequest,
      data: {'requesterId': requesterId, 'agree': agree},
    );
    _send(msg);
  }

  /// Records what this device's camera actually delivers and shares it with the room.
  void reportCameraSpecs(CameraSpecs specs) {
    state = state.copyWith(cameraSpecs: specs);
    _sendCameraSpecs();
  }

  void _sendCameraSpecs() {
    final specs = state.cameraSpecs;
    if (specs == null || state.roomId == null) return;
    _send(
      RecordMessage(
        type: RecordMessageType.updateCameraInfo,
        data: {'cameraSpecs': specs.toJson()},
      ),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  /// Host only: remove a device from the room.
  void kickMember(String targetMemberId) {
    if (state.role != RecordRole.master) return;
    _send(
      RecordMessage(type: RecordMessageType.kickMember, data: {'targetMemberId': targetMemberId}),
    );
  }

  /// Host only: tell the cameras that are not ready that recording was attempted.
  void notifyNotReady() {
    if (state.role != RecordRole.master) return;
    _send(RecordMessage(type: RecordMessageType.notifyNotReady, data: {}));
  }

  Future<void> _loadDeviceName() async {
    final name = await DeviceNameStore.load();
    if (!mounted || name.isEmpty) return;
    _deviceName = name;
    // the phone may already be in a room (e.g. a host going back to its room right at launch)
    if (state.roomId != null) _sendDeviceName();
  }

  /// Names this phone (cut to [DeviceNameStore.maxLength]); kept for next time and shown to the room.
  void setDeviceName(String name) {
    final trimmed = name.trim();
    final cut = trimmed.length > DeviceNameStore.maxLength
        ? trimmed.substring(0, DeviceNameStore.maxLength)
        : trimmed;
    if (cut == _deviceName) return;
    _deviceName = cut;
    unawaited(DeviceNameStore.save(cut));
    if (state.roomId != null) _sendDeviceName();
  }

  void _sendDeviceName() {
    _send(
      RecordMessage(type: RecordMessageType.updateDeviceName, data: {'deviceName': _deviceName}),
      reportError: false,
      connectIfNeeded: false,
    );
  }

  void leaveRoom() {
    if (_activeLocalRequestId != null) {
      unawaited(_ref.read(analysisRunControllerProvider.notifier).cancel());
      _activeLocalRequestId = null;
    }
    _stopRejoining();
    _heartbeatTimer?.cancel();
    _hostGoneTimer?.cancel();
    // left on purpose, not a lost connection: written straight away, the socket closes next
    if (state.roomId != null) {
      try {
        _channel?.sink.add(
          jsonEncode(RecordMessage(type: RecordMessageType.leaveRoom, data: {}).toJson()),
        );
      } catch (_) {}
    }
    _channel?.sink.close();
    unawaited(LastHostRoomStore.clear());
    state = RecordState(uploadQueue: state.uploadQueue);
  }

  @override
  void dispose() {
    if (_activeLocalRequestId != null) {
      unawaited(_ref.read(analysisRunControllerProvider.notifier).cancel());
      _activeLocalRequestId = null;
    }
    _stopRejoining();
    _heartbeatTimer?.cancel();
    _hostGoneTimer?.cancel();
    _storageTimer?.cancel();
    final channel = _channel;
    _channel = null;
    channel?.sink.close();
    super.dispose();
  }
}

final recordControllerProvider = StateNotifierProvider<RecordController, RecordState>((ref) {
  ref.watch(authProvider);
  return RecordController(ref);
});

/// A camera shows the host and monitors what it sees; a filming host does too, once a monitor
/// watches the room.
bool sendsCameraPreview(RecordState state) =>
    state.myCameraIndex != null &&
    (state.role == RecordRole.slave ||
        (state.role == RecordRole.master && state.members.any((member) => member.isMonitor)));

final recordTourDemoInRoomProvider = StateProvider<bool>((ref) => false);
final recordTourDemoRoleProvider = StateProvider<RecordRole>((ref) => RecordRole.master);

final recordTourAnchorFullscreenOpenProvider = StateProvider<bool>((ref) => false);

enum RecordTourAnchorStage {
  normalFullscreen, // 全螢幕相機預覽（尚未進入錨點設定）
  anchorMode, // 6 點跑道錨點校正畫布模式
  distanceDialog, // 輸入跑道實際物理長度對話框
  calibratedFullscreen, // 校正完成後的全螢幕預覽（無錨點殘留，左上角綠燈就緒）
}

final recordTourAnchorStageProvider = StateProvider<RecordTourAnchorStage>(
  (ref) => RecordTourAnchorStage.normalFullscreen,
);
