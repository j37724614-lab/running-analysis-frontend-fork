import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/level/anchor_shift_watch.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/camera_in_use.dart';
import 'package:frontend/feature/record/camera_page/camera_loading_shimmer.dart';
import 'package:frontend/feature/record/camera_page/camera_preview_stack.dart';
import 'package:frontend/feature/record/camera_page/full_screen_camera_page.dart';
import 'package:frontend/feature/record/camera_page/record_camera.dart';
import 'package:frontend/feature/record/camera_lifecycle.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/photos_backup/keep_takes_in_photos.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup.dart';
import 'package:frontend/feature/record/record_only_filename.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/utils/download_helper/download_helper.dart';
import 'package:frontend/feature/record/sync/in_flight_task.dart';
import 'package:frontend/feature/record/live_upload/live_upload.dart';
import 'package:frontend/feature/record/live_upload/recording_parts.dart';
import 'package:frontend/feature/record/recorded_local_analysis_request.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/upload/local_video_stager_factory.dart';
import 'package:mime/mime.dart';
import 'package:toastification/toastification.dart';
import 'package:frontend/feature/record/camera_snapshot/camera_snapshot.dart';
import 'package:frontend/feature/record/camera_snapshot/snapshot_schedule.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_check.dart';
import 'package:frontend/feature/record/camera_specs/camera_track.dart';
import 'package:frontend/feature/record/lens/back_lens_ids.dart';
import 'package:frontend/feature/record/lens/lens_zoom.dart';
import 'package:frontend/feature/record/level/camera_level_helper.dart';
import 'package:frontend/feature/record/level/camera_level_model.dart';
import 'package:frontend/feature/record/level/level_shift_monitor.dart';

class RecordCameraView extends ConsumerStatefulWidget {
  const RecordCameraView({super.key});

  @override
  ConsumerState<RecordCameraView> createState() => _RecordCameraViewState();
}

/// Tells the full-screen page that the camera changed.
class _CameraPageChanges extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// What the upload of a take needs, read when it stops.
typedef _StoppedTake = ({
  RecordController controller,
  RecordState state,
  bool keepInPhotos,
  LiveUpload? liveUpload,
});

class _RecordCameraViewState extends ConsumerState<RecordCameraView>
    with WidgetsBindingObserver
    implements RecordCamera {
  final _changes = _CameraPageChanges();

  // what the screens see of this camera (RecordCamera)
  @override
  Listenable get changes => _changes;
  @override
  CameraController? get controller => _controller;
  @override
  bool get isUploading => _isUploading;
  @override
  double get zoom => _currentZoom;
  @override
  double get minZoom => _minZoom;
  @override
  double get maxZoom => _maxZoom;
  @override
  bool get hasUltraWide => _lenses.ultraWide != null;

  static const _recordingStartTimeout = Duration(seconds: 15);
  // How long a stop waits for a start call still in progress (see _stopAtScheduledTime).
  static const _startCallWaitLimit = Duration(seconds: 10);
  static const _recordingStopTimeout = Duration(seconds: 30);
  // the longest a stop takes once the page is closed, which ends its wait for the scheduled time
  static const _stopLimit = Duration(seconds: 45);

  CameraController? _controller;
  bool _isInitialized = false;
  bool _isUploading = false;
  // sends the video of the take under way; see _detachLiveUpload
  LiveUpload? _liveUpload;
  // How late this camera started against the room's common start time, and how long the start
  // call took; reported to the server with the stop timing.
  int? _startLateMs;
  int? _startCallMs;
  final InFlightTask _startCall = InFlightTask();
  final InFlightTask _stopCall = InFlightTask();
  bool _isShowingFullscreen = false;
  bool _isReconfiguringCamera = false;
  // the camera was to be opened again while it was in use: done once the take is over
  bool _isReopenPending = false;

  /// The last stop failed (iOS: "AVAssetWriter could not finish writing!"). The camera plugin then
  /// still reports the camera as recording, so every later take on this phone would fail to start:
  /// the camera is opened afresh as soon as the take is over.
  bool _stopFailed = false;
  // the App was in the background since the camera was opened: iOS may have interrupted it
  bool _wasInterruptedByBackground = false;
  // the camera being opened (see _initializeCamera); one opening at a time
  Future<void>? _cameraOpening;
  bool _isCaptureOrientationLocked = false;

  List<CameraDescription> _allBackCameras = [];
  BackLenses _lenses = const BackLenses(main: 0);
  bool _onUltraWide = false;

  // the zoom as the built-in Camera numbers it (see LensZoom); kept in the room's state
  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;

  // The host sees what this camera shows (see _sendSnapshot and snapshot_schedule.dart) and is
  // told when it was moved.
  DateTime? _lastSnapshotAt;
  @override
  final GlobalKey pagePreviewKey = GlobalKey();
  @override
  final GlobalKey fullscreenPreviewKey = GlobalKey();
  Timer? _snapshotTimer;
  bool _isCapturingSnapshot = false;
  // live white-board check on the preview (long-jump rooms), see checkBoard
  Timer? _boardTimer;
  bool _isCheckingBoard = false;
  final LevelShiftMonitor _levelShiftMonitor = LevelShiftMonitor();
  final AnchorShiftWatch _anchorShiftWatch = AnchorShiftWatch();
  StreamSubscription<CameraLevelData>? _levelSubscription;
  CameraLevelData? _latestLevel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _snapshotTimer = Timer.periodic(snapshotCheckInterval, (_) => _sendSnapshotIfDue());
    _boardTimer = Timer.periodic(kTakeoffBoardLiveInterval, (_) => checkBoard());
    _levelSubscription = CameraLevelHelper.instance.levelStream.listen(_onLevel);
    if (!kIsWeb) unawaited(photosBackup.retryPending()); // videos Photos refused last time
  }

  void _sendSnapshotIfDue() {
    final due = isSnapshotDue(
      lastSentAt: _lastSnapshotAt,
      now: DateTime.now(),
      isRecording: ref.read(recordControllerProvider).status == RecordStatus.recording,
    );
    if (due) unawaited(_sendSnapshot());
  }

  /// Shows the host and monitors what this camera sees, from the preview on screen (the camera
  /// itself is not touched, so a recording goes on undisturbed). Not while a video uploads, which
  /// needs the bandwidth, nor on the host's own phone unless a monitor watches.
  Future<void> _sendSnapshot() async {
    if (!mounted || _isCapturingSnapshot || !_isInitialized || _isUploading) return;
    final state = ref.read(recordControllerProvider);
    if (!sendsCameraPreview(state) || state.roomId == null) return;
    if (state.status == RecordStatus.uploading) return;
    _isCapturingSnapshot = true;
    try {
      final image = await captureCameraSnapshot(
        _isShowingFullscreen ? fullscreenPreviewKey : pagePreviewKey,
      );
      if (image != null && mounted) {
        ref.read(recordControllerProvider.notifier).sendCameraPreview(image, level: _latestLevel);
        _lastSnapshotAt = DateTime.now();
      }
    } catch (e) {
      if (kDebugMode) print('相機畫面截圖失敗: $e');
    } finally {
      _isCapturingSnapshot = false;
    }
  }

  /// Looks for the white take-off board on what the preview shows now (long-jump rooms), so the
  /// badge and the box follow a camera that was moved or a board that got covered. Paused while
  /// recording or uploading; the last result stays, with its time.
  @override
  Future<void> checkBoard() async {
    if (!mounted || _isCheckingBoard || !_isInitialized || _isUploading) return;
    if (_controller?.value.isRecordingVideo ?? false) return;
    _isCheckingBoard = true;
    try {
      await checkTakeoffBoardOnPreview(
        ref,
        _isShowingFullscreen ? fullscreenPreviewKey : pagePreviewKey,
      );
    } finally {
      _isCheckingBoard = false;
    }
  }

  /// A camera that was knocked or moved has a different framing, and its anchors no longer fit:
  /// the host sees the new framing right away, and during a take is also alerted.
  void _onLevel(CameraLevelData level) {
    if (!level.isAvailable) return;
    _latestLevel = level;
    _watchAnchors(level);
    final moved = _levelShiftMonitor.update(level, DateTime.now());
    if (moved == null || !mounted) return;
    final state = ref.read(recordControllerProvider);
    if (state.myCameraIndex == null || state.roomId == null) return;
    final record = ref.read(recordControllerProvider.notifier);
    if (isTakeoffBoardCamera(state)) record.invalidateCameraCalibration();
    record.sendLevelAlert(moved);
    unawaited(_sendSnapshot());
  }

  /// Between takes, a camera moved after its anchors were set says so (no popup: a banner on this
  /// phone, a mark for the host); during a take the level alert does.
  void _watchAnchors(CameraLevelData level) {
    final state = ref.read(recordControllerProvider);
    if (state.status == RecordStatus.recording || state.myCameraIndex == null) return;
    if (_anchorShiftWatch.update(level, DateTime.now())) {
      ref.read(recordControllerProvider.notifier).reportAnchorMoved(_anchorShiftWatch.moved);
    }
  }

  void _listenToAnchors() {
    // the anchors' level: when they are set, and when the user says they still fit
    ref.listen(recordControllerProvider.select((s) => s.anchorResult), (previous, next) {
      _anchorShiftWatch.anchorsSetAt(next == null ? null : _latestLevel);
    });
    ref.listen<int>(recordControllerProvider.select((s) => s.anchorConfirmTick), (previous, next) {
      _anchorShiftWatch.anchorsSetAt(
        ref.read(recordControllerProvider).anchorIsSet ? _latestLevel : null,
      );
    });
  }

  /// Opens the camera; an opening already under way is waited for instead of starting another.
  Future<void> _initializeCamera() =>
      _cameraOpening ??= _openCameraWithRetries().whenComplete(() => _cameraOpening = null);

  /// Tries [cameraOpenRetries] more times after a failure (the camera can still be busy right after
  /// another App let it go); a missing permission is reported at once.
  Future<void> _openCameraWithRetries() async {
    for (var failedAttempts = 0; ; failedAttempts++) {
      try {
        await _openCamera();
        return;
      } catch (e) {
        if (kDebugMode) print('相機初始化失敗: $e');
        await _discardUnopenedCamera();
        if (!mounted) return;
        if (!shouldRetryCameraOpen(e, failedAttempts: failedAttempts + 1)) {
          _showCameraOpenError(e);
          return;
        }
        await Future<void>.delayed(cameraOpenRetryDelay);
        if (!mounted) return;
      }
    }
  }

  Future<void> _discardUnopenedCamera() async {
    final camera = _controller;
    _controller = null;
    try {
      await camera?.dispose();
    } catch (_) {
      // it never opened; nothing to release
    }
  }

  void _showCameraOpenError(Object error) {
    toastification.show(
      context: context,
      title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
      description: Text(
        isCameraPermissionError(error)
            ? '沒有相機權限：請到「設定」開啟這個 App 的相機權限，回到 App 後會自動重新開啟相機。'
            : '無法存取相機: $error',
      ),
      type: ToastificationType.error,
      style: ToastificationStyle.minimal,
      alignment: Alignment.bottomCenter,
      autoCloseDuration: const Duration(seconds: 4),
    );
  }

  Future<void> _openCamera() async {
    if (kDebugMode) print('正在獲取可用相機...');
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      if (kDebugMode) print('找不到任何相機');
      return;
    }

    // 找出所有後置鏡頭項目
    _allBackCameras = cameras
        .where((camera) => camera.lensDirection == CameraLensDirection.back)
        .toList();

    // 主鏡頭（1x）和超廣角（0.5x）：iOS 直接告訴我們，其他平台看鏡頭名稱
    final ids = await readBackLensIds();
    _lenses = BackLenses.pick(
      [for (final camera in _allBackCameras) camera.name],
      mainId: ids.main,
      ultraWideId: ids.ultraWide,
    );
    // 房間裡記住的倍率決定開哪顆鏡頭：換 FPS、重開相機後仍是設定錨點時的鏡頭和倍率
    _currentZoom = ref.read(recordControllerProvider).cameraZoom;
    _onUltraWide = LensZoom.usesUltraWide(_currentZoom, hasUltraWide: hasUltraWide);

    final selectedCamera = _allBackCameras.isNotEmpty
        ? _allBackCameras[_onUltraWide ? _lenses.ultraWide! : _lenses.main]
        : cameras.first;

    _controller = CameraController(
      selectedCamera,
      ResolutionPreset.veryHigh, // 1080p
      fps: recordingCaptureFps(ref.read(recordControllerProvider)),
      // the analysis uses no sound; without the microphone a refused microphone permission cannot
      // keep the camera from opening
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await _controller!.initialize();

    // 縮放範圍：有超廣角時 0.5x–2x，沒有時 1x–2x（照內建相機的倍率）
    var canZoom = false;
    try {
      final hardwareMax = await _controller!.getMaxZoomLevel();
      canZoom = hardwareMax > await _controller!.getMinZoomLevel();
      final range = LensZoom.range(
        hasUltraWide: hasUltraWide,
        // on the ultra-wide the main lens's reach is not known here; every main lens does 2x
        mainMax: _onUltraWide ? LensZoom.maxZoom : hardwareMax,
      );
      _minZoom = range.min;
      _maxZoom = range.max;
      _currentZoom = _currentZoom.clamp(_minZoom, _maxZoom).toDouble();
      if (canZoom) await _applyZoom(_currentZoom);
    } catch (e) {
      if (kDebugMode) print('此裝置不支援縮放功能: $e');
      // 縮放失敗不中斷初始化：維持目前鏡頭，不能再調整
      _minZoom = _currentZoom;
      _maxZoom = _currentZoom;
    }

    if (kIsWeb && !canZoom) {
      // No zoom to apply, so ask the browser for the frame rate on its own.
      try {
        await applyCameraConstraints(fps: _captureFps);
      } catch (e) {
        if (kDebugMode) print('無法設定 FPS: $e');
      }
    }

    await _reportCameraSpecs(_controller!);

    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }
  }

  int get _captureFps => recordingCaptureFps(ref.read(recordControllerProvider));

  /// Sets [zoom] (the built-in Camera's numbers) on the open lens. On the web the zoom is sent
  /// together with the frame rate (see applyCameraConstraints).
  Future<void> _applyZoom(double zoom) async {
    final camera = _controller!;
    final hardwareZoom = LensZoom.hardwareZoom(
      zoom,
      onUltraWide: _onUltraWide,
    ).clamp(await camera.getMinZoomLevel(), await camera.getMaxZoomLevel()).toDouble();
    if (kIsWeb) {
      await applyCameraConstraints(fps: _captureFps, zoom: hardwareZoom);
    } else {
      await camera.setZoomLevel(hardwareZoom);
    }
  }

  /// Moves to [zoom] (a preset, or where the slider was let go), opening the other lens when the
  /// zoom crosses 1x. The anchor does not fit the new frame any more.
  @override
  Future<void> setZoom(double zoom) async {
    if (_controller == null || _isReconfiguringCamera) return;
    final target = zoom.clamp(_minZoom, _maxZoom).toDouble();
    final record = ref.read(recordControllerProvider.notifier);
    record.invalidateCameraCalibration();
    record.setCameraZoom(target);
    setState(() => _currentZoom = target);
    _changes.notify();
    if (LensZoom.usesUltraWide(target, hasUltraWide: hasUltraWide) != _onUltraWide) {
      await _reopenCamera();
      return;
    }
    try {
      await _applyZoom(target);
    } catch (e) {
      if (kDebugMode) print('無法設定縮放倍率: $e');
    }
  }

  /// Live on the open lens; across 1x the other lens opens on letting go.
  @override
  Future<void> previewZoom(double zoom) async {
    setState(() => _currentZoom = zoom);
    _changes.notify();
    final isSameLens = LensZoom.usesUltraWide(zoom, hasUltraWide: hasUltraWide) == _onUltraWide;
    try {
      if (_controller != null && isSameLens) await _applyZoom(zoom);
    } catch (e) {
      if (kDebugMode) print('無法設定縮放倍率: $e');
    }
  }

  /// Tells the room what this camera actually delivers, so the host can spot an FPS mismatch.
  Future<void> _reportCameraSpecs(CameraController camera) async {
    try {
      final specs = await readCameraSpecs(camera);
      if (specs != null && mounted) {
        ref.read(recordControllerProvider.notifier).reportCameraSpecs(specs);
      }
    } catch (e) {
      if (kDebugMode) print('無法讀取相機規格: $e');
    }
  }

  bool get _isCameraInUse => isCameraInUse(
    status: ref.read(recordControllerProvider).status,
    isRecordingVideo: _controller?.value.isRecordingVideo ?? false,
  );

  /// Opens the camera again (a new FPS, the other lens, a fresh web preview). While the camera is in
  /// use that would end the take, so it waits until the take is over (see _reopenIfPending).
  Future<void> _reopenCamera() async {
    if (_isReconfiguringCamera || !mounted) return;
    if (_isCameraInUse) {
      _isReopenPending = true;
      return;
    }
    _isReopenPending = false;
    await _replaceCamera();
  }

  /// Closes the camera and opens a new one, whatever the room is doing (callers check that).
  Future<void> _replaceCamera() async {
    _isReconfiguringCamera = true;
    try {
      if (mounted) setState(() => _isInitialized = false);
      final oldCamera = _controller;
      _controller = null;
      await oldCamera?.dispose();
      _wasInterruptedByBackground = false;
      await _initializeCamera();
    } finally {
      _isReconfiguringCamera = false;
    }
    _changes.notify();
  }

  void _reopenIfPending() {
    if (_isReopenPending) unawaited(_reopenCamera());
  }

  bool get _isCameraOpen {
    final camera = _controller;
    return camera != null && camera.value.isInitialized && !camera.value.hasError;
  }

  @override
  bool get isPreviewAvailable => _isInitialized && _isCameraOpen;

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    // the browser handles a hidden tab's camera itself
    if (kIsWeb || !mounted) return;
    final action = cameraActionOnLifecycle(
      lifecycle,
      cameraInUse: _isCameraInUse,
      cameraOpen: _isCameraOpen,
      cameraOpening: _cameraOpening != null || _isReconfiguringCamera,
      wasInterrupted: _wasInterruptedByBackground,
    );
    switch (action) {
      case CameraLifecycleAction.none:
        return;
      case CameraLifecycleAction.release:
        _wasInterruptedByBackground = true;
        unawaited(_releaseCamera());
      case CameraLifecycleAction.noteInterruption:
        _wasInterruptedByBackground = true;
      case CameraLifecycleAction.reopen:
        unawaited(_reopenAfterBackground());
    }
  }

  /// Lets the camera go while the App is in the background; the room sees this camera as not ready
  /// until it is open again.
  Future<void> _releaseCamera() async {
    final camera = _controller;
    if (camera == null) return;
    _controller = null;
    if (mounted) setState(() => _isInitialized = false);
    _changes.notify();
    _reportCameraReady(cameraOpen: false);
    await camera.dispose();
  }

  /// Back in the App: a new camera now, or once the take that went on in the background is over.
  Future<void> _reopenAfterBackground() async {
    await _reopenCamera();
    if (mounted && _isCameraOpen) _reportCameraReady(cameraOpen: true);
  }

  void _reportCameraReady({required bool cameraOpen}) {
    final state = ref.read(recordControllerProvider);
    if (state.myCameraIndex == null) return;
    ref
        .read(recordControllerProvider.notifier)
        .updateReadyStatus(cameraOpen && state.cameraIsReady);
  }

  void _listenToRecordingFps() {
    ref.listen<int>(recordControllerProvider.select((state) => state.fps), (previous, next) {
      if (previous != null && previous != next) {
        unawaited(_reopenCamera());
      }
    });
  }

  Future<void> _stopRecordingAfterStartTimeout(CameraController camera) async {
    try {
      await camera.stopVideoRecording();
    } catch (_) {
      // The actionable error is the start timeout; cleanup is best effort.
    }
    await _unlockCaptureOrientation();
  }

  /// The camera for the take about to start: opened again first when the App was in the
  /// background, the camera failed or a reopen waited for the room, then set up for recording.
  /// Null when no camera can record.
  Future<CameraController?> _cameraReadyToRecord() async {
    if (_needsNewCameraBeforeRecording) {
      await _cameraOpening; // an opening already under way
      if (_needsNewCameraBeforeRecording && !_isReconfiguringCamera) {
        _isReopenPending = false;
        await _replaceCamera();
      }
    }
    final camera = _controller;
    if (camera == null || !camera.value.isInitialized || camera.value.isRecordingVideo) return null;
    if (!kIsWeb) await _prepareToRecord(camera);
    return camera;
  }

  bool get _needsNewCameraBeforeRecording =>
      _wasInterruptedByBackground || _isReopenPending || !_isCameraOpen;

  /// Locks the video to the side the phone is held on now, and has iOS set up the recording ahead
  /// of the start time so the take starts sooner (other platforms do nothing for it).
  Future<void> _prepareToRecord(CameraController camera) async {
    final orientation = landscapeCaptureOrientation(camera.value.deviceOrientation);
    if (orientation != null) {
      try {
        await camera.lockCaptureOrientation(orientation);
        _isCaptureOrientationLocked = true;
      } catch (e) {
        if (kDebugMode) print('無法鎖定錄影方向: $e');
      }
    }
    try {
      await camera.prepareForVideoRecording();
    } catch (e) {
      if (kDebugMode) print('無法預先準備錄影: $e');
    }
  }

  /// After the take the preview follows the phone again.
  Future<void> _unlockCaptureOrientation() async {
    if (!_isCaptureOrientationLocked) return;
    _isCaptureOrientationLocked = false;
    final camera = _controller;
    if (camera == null || !camera.value.isInitialized) return;
    try {
      await camera.unlockCaptureOrientation();
    } catch (e) {
      if (kDebugMode) print('無法解除錄影方向鎖定: $e');
    }
  }

  bool get _isStillStarting =>
      mounted && ref.read(recordControllerProvider).status == RecordStatus.recording;

  /// Stops this camera at the room's common stop time and reports how late it was, with the reason
  /// when it has no video. Waits first for that time, and for a start call still in progress (a
  /// short take can be stopped before startVideoRecording() returned). Returns null without a video.
  Future<XFile?> _stopAtScheduledTime(RecordController recordController) async {
    try {
      return await _stopCall.run(() => _stopWhenScheduled(recordController));
    } finally {
      await _unlockCaptureOrientation();
      if (_stopFailed) {
        _stopFailed = false;
        unawaited(_replaceCameraAfterFailedStop());
      } else {
        _reopenIfPending();
      }
    }
  }

  Future<void> _replaceCameraAfterFailedStop() async {
    if (!mounted) return;
    if (_isReconfiguringCamera) {
      _isReopenPending = true; // opened again before the next take (_cameraReadyToRecord)
      return;
    }
    _isReopenPending = false;
    await _replaceCamera();
  }

  Future<XFile?> _stopWhenScheduled(RecordController recordController) async {
    await recordController.waitForScheduledStop(isCancelled: () => !mounted);
    final takeLevel = _levelShiftMonitor.stopRecording();
    await _startCall.waitForCompletion(_startCallWaitLimit);
    final stopLateMs = recordController.msLate(recordController.scheduledStopTime);
    final camera = _controller;
    void report(RecordingFailure? failure) =>
        _reportSyncTiming(recordController, stopLateMs, failure, takeLevel);
    if (camera == null || !camera.value.isInitialized || !camera.value.isRecordingVideo) {
      report(RecordingFailure.notRecording);
      return null;
    }
    try {
      final file = await camera.stopVideoRecording().timeout(_recordingStopTimeout);
      report(null);
      return file;
    } catch (_) {
      _stopFailed = true;
      report(RecordingFailure.stopFailed);
      rethrow;
    }
  }

  void _reportSyncTiming(
    RecordController recordController,
    int? stopLateMs,
    RecordingFailure? failure,
    TakeLevel? takeLevel,
  ) {
    recordController.reportSyncTiming(
      startLateMs: _startLateMs,
      startCallMs: _startCallMs,
      stopLateMs: stopLateMs,
      failure: failure,
      takeLevel: takeLevel,
    );
  }

  void _listenToRecordingStatus() {
    ref.listen(recordControllerProvider.select((s) => s.status), (prev, next) async {
      if (next == RecordStatus.ready) _reopenIfPending();
      if (next == RecordStatus.recording) {
        // joined during the take: this camera has no part in it
        if (ref.read(recordControllerProvider).sittingOutTake) return;
        if (mounted) {
          setState(() {
            _isUploading = false;
          });
        }
        await _startTake();
      } else if (next == RecordStatus.uploading) {
        await _stopTake();
      } else if (next == RecordStatus.ready && prev == RecordStatus.uploading) {
        if (mounted) {
          setState(() {
            _isUploading = false;
          });
        }
      }
    });
  }

  /// Starts recording at the room's common start time, and uploading along with it.
  Future<void> _startTake() async {
    // first: the phone sets up the parts together with the recording, ahead of the start time
    final liveUpload = await _prepareLiveUpload();
    if (!_isStillStarting || !await _startRecording()) unawaited(liveUpload?.cancel());
  }

  /// Whether this camera is recording; if not, the room has been told why unless it stopped the
  /// take meanwhile.
  Future<bool> _startRecording() async {
    final camera = await _cameraReadyToRecord();
    if (!_isStillStarting) {
      unawaited(_unlockCaptureOrientation());
      return false;
    }
    final recordController = ref.read(recordControllerProvider.notifier);
    if (camera == null) {
      recordController.reportRecordingFailure(
        '無法開始錄影：相機尚未完成初始化，請重新開啟相機後再試。',
        failure: RecordingFailure.startFailed,
      );
      return false;
    }
    // Every phone waits for the same start time on the server clock, so the videos line up.
    _startLateMs = null;
    _startCallMs = null;
    await recordController.waitForScheduledStart(isCancelled: () => !_isStillStarting);
    if (!_isStillStarting) {
      unawaited(_unlockCaptureOrientation());
      return false;
    }
    try {
      final startCall = Stopwatch()..start();
      await _startCall.run(() => camera.startVideoRecording().timeout(_recordingStartTimeout));
      _startCallMs = startCall.elapsedMilliseconds;
      _startLateMs = recordController.msLate(recordController.scheduledStartTime);
      _levelShiftMonitor.startRecording(_latestLevel);
      return true;
    } on TimeoutException {
      if (camera.value.isRecordingVideo) {
        unawaited(_stopRecordingAfterStartTimeout(camera));
      } else {
        unawaited(_unlockCaptureOrientation());
      }
      recordController.reportRecordingFailure(
        '開始錄影超過 15 秒沒有回應，已停止等待，請重新錄影。',
        failure: RecordingFailure.startFailed,
      );
    } catch (e) {
      if (kDebugMode) print('錄影啟動失敗: $e');
      unawaited(_unlockCaptureOrientation());
      recordController.reportRecordingFailure('無法開始錄影：$e', failure: RecordingFailure.startFailed);
    }
    return false;
  }

  /// Stops at the room's common stop time and uploads the video, also when the phone leaves the room
  /// meanwhile, and this view with it: so everything the upload needs is read first.
  Future<void> _stopTake() async {
    final take = (
      controller: ref.read(recordControllerProvider.notifier),
      state: ref.read(recordControllerProvider),
      keepInPhotos: !kIsWeb && ref.read(keepTakesInPhotosProvider),
      liveUpload: _detachLiveUpload(),
    );
    try {
      final file = await _stopRecording(take.controller);
      if (file != null) await _processUpload(file, take);
    } finally {
      unawaited(take.liveUpload?.cancel()); // when it never came to the upload
    }
  }

  /// The take's video; null when there is none, and the room has been told why.
  Future<XFile?> _stopRecording(RecordController recordController) async {
    try {
      final file = await _stopAtScheduledTime(recordController);
      if (file == null) {
        recordController.reportRecordingFailure('無法停止錄影：沒有可處理的錄影檔，請重新錄影。');
      }
      return file;
    } on TimeoutException {
      recordController.reportRecordingFailure('停止錄影超過 30 秒沒有回應，沒有開始分析，請重新錄影。');
    } catch (e) {
      if (kDebugMode) print('錄影停止失敗: $e');
      recordController.reportRecordingFailure('無法停止錄影：$e');
    }
    return null;
  }

  /// Has the phone write this take in parts too, when it is one to upload while it is recorded, and
  /// sends them as they appear.
  Future<LiveUpload?> _prepareLiveUpload() async {
    _dropLiveUpload(); // of an earlier take
    if (!isUploadedWhileRecording(ref.read(recordControllerProvider))) return null;
    final backend = ref.read(backendProvider);
    final parts = await ref.read(prepareRecordingPartsProvider)();
    if (parts == null) return null;
    final upload = LiveUpload(backend, parts);
    if (mounted) _liveUpload = upload;
    return upload;
  }

  /// The live upload of the take that stopped, now the caller's to finish or cancel.
  LiveUpload? _detachLiveUpload() {
    final upload = _liveUpload;
    _liveUpload = null;
    return upload;
  }

  void _dropLiveUpload() => unawaited(_detachLiveUpload()?.cancel());

  /// 補上副檔名與 MIME 類型。App 的錄影留在檔案裡（上傳時才串流讀取，不整支讀進記憶體）；
  /// 網頁沒有檔案路徑，讀出影片位元組。
  static Future<UploadVideoFile> _toUploadFile(XFile file) async {
    var filename = file.name;
    final mimeType = lookupMimeType(filename) ?? file.mimeType ?? 'video/webm';
    if (!filename.contains('.')) {
      final ext = extensionFromMime(mimeType) ?? (mimeType.contains('mp4') ? 'mp4' : 'webm');
      filename = '$filename.$ext';
    }
    if (kIsWeb) {
      return UploadVideoFile(
        bytes: await file.readAsBytes(),
        filename: filename,
        mimeType: mimeType,
      );
    }
    return UploadVideoFile.onDisk(
      path: file.path,
      length: await file.length(),
      filename: filename,
      mimeType: mimeType,
    );
  }

  /// 網路慢模式：停止錄影後影片直接進待上傳佇列，房間馬上可以錄下一趟。
  void _listenToQueuedStops() {
    ref.listen<int>(recordControllerProvider.select((s) => s.queuedStopCount), (prev, next) {
      if (prev == null || next <= prev) return;
      _dropLiveUpload(); // the video stays on the phone, or waits its turn in the queue
      final state = ref.read(recordControllerProvider);
      final snapshot = state.stoppedRecording;
      if (snapshot != null && state.stoppedTakeRecordOnly) {
        unawaited(_stopAndKeep(snapshot));
      } else if (snapshot != null) {
        unawaited(
          _stopAndQueue(
            snapshot,
            incomplete: state.stoppedTakeIncomplete,
            keepInPhotos: ref.read(keepTakesInPhotosProvider),
          ),
        );
      }
    });
  }

  /// 純錄影: the video stays with this phone, in Photos (in the App) or as a download (on the web);
  /// nothing is uploaded.
  Future<void> _stopAndKeep(RecordingSnapshot snapshot) async {
    final controller = ref.read(recordControllerProvider.notifier);
    try {
      final file = await _stopAtScheduledTime(controller);
      if (file == null) {
        controller.reportRecordingFailure('無法停止錄影：沒有可處理的錄影檔，請重新錄影。');
        return;
      }
      final name = recordOnlyFilename(
        cameraIndex: snapshot.cameraIndex,
        recordedAt: snapshot.recordedAt,
        deviceName: controller.deviceName,
        runnerName: snapshot.runnerName,
        extension: kIsWeb
            ? extensionFromMime(lookupMimeType(file.name) ?? file.mimeType ?? 'video/webm') ??
                  'webm'
            : 'mp4',
      );
      final size = await file.length();
      final String message;
      if (kIsWeb) {
        await saveBytesToFile(await file.readAsBytes(), name);
        message = '影片已下載：$name';
      } else {
        message = switch (await photosBackup.keep(file.path, name: name)) {
          PhotosBackupResult.inPhotos => '影片已存到相簿：$name',
          PhotosBackupResult.pending => '存進相簿失敗（可能沒有權限或空間不足），先留在 App 內，之後會自動再存。',
          PhotosBackupResult.failed => throw Exception('影片存不進相簿，也無法留在 App 內'),
        };
      }
      controller.reportVideoSaved(
        snapshot.runSessionId,
        savedTo: kIsWeb ? 'download' : 'photos',
        sizeBytes: size,
      );
      // also after leaving the room: the App shows it wherever the user is
      toastification.show(
        context: mounted ? context : null,
        title: const Text('純錄影完成', style: TextStyle(fontWeight: FontWeight.bold)),
        description: Text(message),
        type: ToastificationType.success,
        style: ToastificationStyle.minimal,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 4),
      );
    } on TimeoutException {
      controller.reportRecordingFailure('停止錄影超過 30 秒沒有回應，影片沒有保存，請重新錄影。');
    } catch (e) {
      if (kDebugMode) print('純錄影停止或保存失敗: $e');
      controller.reportRecordingFailure('純錄影的影片沒有保存：$e', failure: RecordingFailure.notSaved);
    }
  }

  /// A take that misses a camera, or that this phone recorded past, may never be analysed: its video
  /// also goes to Photos, before the queue takes the file. With 「每一趟都存一份到相簿」 every take
  /// does.
  Future<void> _stopAndQueue(
    RecordingSnapshot snapshot, {
    bool incomplete = false,
    bool keepInPhotos = false,
  }) async {
    final controller = ref.read(recordControllerProvider.notifier);
    try {
      final file = await _stopAtScheduledTime(controller);
      if (file == null) {
        controller.reportRecordingFailure('無法停止錄影：沒有可處理的錄影檔，請重新錄影。');
        return;
      }
      final backup = (incomplete || keepInPhotos) && !kIsWeb
          ? await photosBackup.save(file.path)
          : null;
      await controller.queueRecording(await _toUploadFile(file), snapshot);
      if (mounted) {
        toastification.show(
          context: context,
          title: const Text('已加入待上傳佇列', style: TextStyle(fontWeight: FontWeight.bold)),
          description: Text(
            '相機 ${snapshot.cameraIndex + 1} 的影片已存在這台裝置，會在背景上傳。'
            '${switch (backup) {
              PhotosBackupResult.inPhotos when incomplete => '這一趟不完整，也另存了一份到相簿。',
              PhotosBackupResult.inPhotos => '也存了一份到相簿。',
              PhotosBackupResult.pending => '存進相簿失敗，先留在 App 內，之後會自動再存。',
              _ => '',
            }}',
          ),
          type: ToastificationType.info,
          style: ToastificationStyle.minimal,
          alignment: Alignment.bottomCenter,
          autoCloseDuration: const Duration(seconds: 3),
        );
      }
    } on TimeoutException {
      controller.reportRecordingFailure('停止錄影超過 30 秒沒有回應，影片沒有存進佇列，請重新錄影。');
    } catch (e) {
      if (kDebugMode) print('停止錄影或加入佇列失敗: $e');
      controller.reportRecordingFailure('無法把影片加入待上傳佇列：$e', failure: RecordingFailure.notSaved);
    }
  }

  Future<void> _processUpload(XFile file, _StoppedTake take) async {
    final (:controller, state: stopped, :keepInPhotos, :liveUpload) = take;
    // until the video is in the upload queue, a failure leaves the room without it
    var failure = RecordingFailure.notSaved;
    PhotosBackupResult? backup;

    if (mounted) {
      setState(() {
        _isUploading = true;
      });
    }

    try {
      if (kDebugMode) {
        print('開始處理自動上傳: 相機 ${stopped.myCameraIndex != null ? stopped.myCameraIndex! + 1 : '未知'}');
      }

      // 「每一趟都存一份到相簿」: before the upload queue (or the local stager) takes the file. Never
      // throws: a video Photos refuses waits in the App and is saved again later.
      if (keepInPhotos) backup = await photosBackup.save(file.path);

      if (stopped.analysisMode == AnalysisMode.local) {
        final stagedPath = await createLocalVideoStager().stage(
          sourcePath: file.path,
          filename: file.name,
        );
        await controller.analyzeRecordedVideoLocally(stagedPath);
        return;
      }

      final snapshot = stopped.stoppedRecording;
      if (snapshot == null) throw Exception('找不到這次錄影的資料');
      final uploadFile = await _toUploadFile(file);
      // 先存進待上傳佇列再上傳：上傳失敗時影片留在佇列裡，可以重試或下載備份。
      final uploaded = await controller.queueRecording(
        uploadFile,
        snapshot,
        uploadNow: true,
        liveUpload: liveUpload,
      );
      failure = RecordingFailure.uploadFailed;
      // left the room meanwhile: the queue has the outcome, and the room is no longer this phone's
      if (!mounted) return;
      if (!uploaded) throw Exception('${_whyNotUploaded(snapshot)}，影片已保留在待上傳佇列');

      if (kDebugMode) print('自動上傳完成: 相機 ${snapshot.cameraIndex + 1}');

      controller.updateReadyStatus(ref.read(recordControllerProvider).cameraIsReady);
      setState(() {
        _isUploading = false;
      });
    } catch (e) {
      if (kDebugMode) print('上傳過程發生錯誤: $e');
      if (!mounted) {
        // left the room meanwhile, which is not told: the video waits in the upload queue, or if it
        // did not get there, in Photos
        if (failure == RecordingFailure.notSaved) {
          controller.reportVideoBackup(backup ?? await photosBackup.save(file.path));
        }
        return;
      }
      controller.reportRecordingFailure('錄影分析無法開始：$e', failure: failure);
      setState(() {
        _isUploading = false;
      });
      toastification.show(
        context: context,
        title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
        description: Text('上傳失敗: $e'),
        type: ToastificationType.error,
        style: ToastificationStyle.minimal,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }

  /// Why the upload queue gave up on this take's video, such as a network that stopped carrying it.
  String _whyNotUploaded(RecordingSnapshot snapshot) {
    final error = ref
        .read(recordControllerProvider)
        .uploadQueue
        .where(
          (item) =>
              item.snapshot.recordedAt == snapshot.recordedAt &&
              item.snapshot.cameraIndex == snapshot.cameraIndex,
        )
        .lastOrNull
        ?.error;
    return error == null ? '上傳失敗' : '上傳失敗（$error）';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _snapshotTimer?.cancel();
    _boardTimer?.cancel();
    _dropLiveUpload();
    unawaited(_levelSubscription?.cancel());
    final camera = _controller;
    if (_stopCall.isRunning) {
      // whoever stops the take gets its video, now or at the scheduled time; only then the camera
      // can go
      unawaited(_stopCall.waitForCompletion(_stopLimit).whenComplete(() => camera?.dispose()));
    } else if (!kIsWeb && camera != null && camera.value.isRecordingVideo) {
      unawaited(_rescueRecording(camera));
    } else {
      camera?.dispose();
    }
    _changes.dispose();
    super.dispose();
  }

  /// The page closed mid-take (for example, the phone left the room): the video would be lost with
  /// the camera, so it ends here and goes to Photos, from where it can be uploaded into its take by
  /// hand (上傳 → 選擇紀錄). The camera is released after that.
  static Future<void> _rescueRecording(CameraController camera) async {
    try {
      final file = await camera.stopVideoRecording().timeout(const Duration(seconds: 10));
      await photosBackup.save(file.path);
    } catch (e) {
      if (kDebugMode) print('錄影中關閉頁面，影片沒能存進相簿: $e');
    } finally {
      await camera.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    _listenToRecordingStatus();
    _listenToRecordingFps();
    _listenToQueuedStops();
    _listenToAnchors();

    // 在進入全螢幕模式時，原位顯示 Shimmer，避免兩個 CameraPreview 同時渲染
    if (!_isInitialized || _isShowingFullscreen) return const CameraLoadingShimmer();

    return CameraPreviewStack(camera: this, isFullscreen: false);
  }

  @override
  Future<void> enterFullscreen() async {
    if (_controller == null) return;
    // Flutter Web: CameraPreview is an HtmlElementView (<video> element). Detaching it from the
    // widget tree breaks the stream connection, so the camera is opened again in each place, which
    // would end a take. The App's preview moves without it.
    if (kIsWeb && _isCameraInUse) {
      toastification.show(
        context: context,
        title: const Text('錄影中無法切換全螢幕', style: TextStyle(fontWeight: FontWeight.bold)),
        description: const Text('這一趟錄完、影片處理好之後再開。'),
        type: ToastificationType.info,
        style: ToastificationStyle.minimal,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 3),
      );
      return;
    }
    CameraLevelHelper.instance.requestPermission();

    setState(() {
      _isShowingFullscreen = true;
      if (kIsWeb) _isInitialized = false; // show shimmer while re-initing
    });
    if (kIsWeb) {
      await _controller?.dispose();
      await _initializeCamera(); // sets _isInitialized = true when done
    }

    if (!mounted) return;

    // 使用 rootNavigator: true 以確保對話框覆蓋整個 App（包括主頁的 AppBar 與 Sidebar）
    await Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute(builder: (context) => FullScreenCameraPage(camera: this)));

    if (!mounted) return;
    setState(() => _isShowingFullscreen = false);
    // the normal web view also needs a fresh camera element (after the take, if one started)
    if (kIsWeb) await _reopenCamera();
  }
}
