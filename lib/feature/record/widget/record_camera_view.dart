import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/camera_in_use.dart';
import 'package:frontend/feature/record/camera_lifecycle.dart';
import 'package:frontend/feature/record/countdown_sound.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/photos_backup/keep_takes_in_photos.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup.dart';
import 'package:frontend/feature/record/sync/in_flight_task.dart';
import 'package:frontend/feature/record/recorded_local_analysis_request.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:frontend/feature/upload/local_video_stager_factory.dart';
import 'package:frontend/widget/loading_icon.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:mime/mime.dart';
import 'package:toastification/toastification.dart';
import 'package:shimmer/shimmer.dart';
import 'package:frontend/feature/record/camera_snapshot/camera_snapshot.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_check.dart';
import 'package:frontend/feature/record/camera_specs/camera_track.dart';
import 'package:frontend/feature/record/lens/back_lens_ids.dart';
import 'package:frontend/feature/record/lens/lens_zoom.dart';
import 'package:frontend/feature/record/level/camera_level_helper.dart';
import 'package:frontend/feature/record/level/camera_level_model.dart';
import 'package:frontend/feature/record/level/camera_level_overlay.dart';
import 'package:frontend/feature/record/level/camera_level_provider.dart';
import 'package:frontend/feature/record/level/level_shift_monitor.dart';
import 'package:frontend/feature/record/widget/reconnecting_banner.dart';
import 'package:frontend/feature/record/widget/sitting_out_banner.dart';
import 'package:frontend/feature/record/widget/upload_queue_badge.dart';

class RecordCameraView extends ConsumerStatefulWidget {
  const RecordCameraView({super.key});

  @override
  ConsumerState<RecordCameraView> createState() => _RecordCameraViewState();
}

class _RecordCameraViewState extends ConsumerState<RecordCameraView>
    with ChangeNotifier, WidgetsBindingObserver {
  static const _recordingStartTimeout = Duration(seconds: 15);
  // How long a stop waits for a start call still in progress (see _stopAtScheduledTime).
  static const _startCallWaitLimit = Duration(seconds: 10);
  static const _recordingStopTimeout = Duration(seconds: 30);

  CameraController? _controller;
  bool _isInitialized = false;
  XFile? _recordedFile;
  bool _isUploading = false;
  // How late this camera started against the room's common start time, and how long the start
  // call took; reported to the server with the stop timing.
  int? _startLateMs;
  int? _startCallMs;
  final InFlightTask _startCall = InFlightTask();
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

  // Timer? _previewTimer;
  // bool _previewTimerStarted = false;

  // The host sees what this camera shows (see _sendSnapshot) and is told when it was moved.
  static const _snapshotInterval = Duration(seconds: 10);
  final GlobalKey _pagePreviewKey = GlobalKey();
  final GlobalKey _fullscreenPreviewKey = GlobalKey();
  Timer? _snapshotTimer;
  bool _isCapturingSnapshot = false;
  // live white-board check on the preview (long-jump rooms), see _checkBoardLive
  Timer? _boardTimer;
  bool _isCheckingBoard = false;
  final LevelShiftMonitor _levelShiftMonitor = LevelShiftMonitor();
  StreamSubscription<CameraLevelData>? _levelSubscription;
  CameraLevelData? _latestLevel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _snapshotTimer = Timer.periodic(_snapshotInterval, (_) => _sendSnapshot());
    _boardTimer = Timer.periodic(kTakeoffBoardLiveInterval, (_) => _checkBoardLive());
    _levelSubscription = CameraLevelHelper.instance.levelStream.listen(_onLevel);
    if (!kIsWeb) unawaited(photosBackup.retryPending()); // videos Photos refused last time
  }

  /// Shows the host what this camera sees, from the preview on screen (the camera itself is not
  /// touched, so a recording goes on undisturbed). Not while a video uploads, which needs the
  /// bandwidth, nor on the host's own phone.
  Future<void> _sendSnapshot() async {
    if (!mounted || _isCapturingSnapshot || !_isInitialized || _isUploading) return;
    final state = ref.read(recordControllerProvider);
    if (state.role != RecordRole.slave || state.roomId == null) return;
    if (state.status == RecordStatus.uploading) return;
    _isCapturingSnapshot = true;
    try {
      final image = await captureCameraSnapshot(
        _isShowingFullscreen ? _fullscreenPreviewKey : _pagePreviewKey,
      );
      if (image != null && mounted) {
        ref.read(recordControllerProvider.notifier).sendCameraPreview(image, level: _latestLevel);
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
  Future<void> _checkBoardLive() async {
    if (!mounted || _isCheckingBoard || !_isInitialized || _isUploading) return;
    final state = ref.read(recordControllerProvider);
    if (!canSelectTakeoffBoard(state) || state.anchorResult?.takeoffLine != null) return;
    if (_controller?.value.isRecordingVideo ?? false) return;
    _isCheckingBoard = true;
    try {
      await checkTakeoffBoardOnPreview(
        ref,
        _isShowingFullscreen ? _fullscreenPreviewKey : _pagePreviewKey,
      );
    } finally {
      _isCheckingBoard = false;
    }
  }

  /// A camera that was knocked or moved has a different framing, and its anchors no longer fit:
  /// the host is told, with the new framing right away.
  void _onLevel(CameraLevelData level) {
    if (!level.isAvailable) return;
    _latestLevel = level;
    final moved = _levelShiftMonitor.update(level, DateTime.now());
    if (moved == null || !mounted) return;
    final state = ref.read(recordControllerProvider);
    if (state.myCameraIndex == null || state.roomId == null) return;
    final record = ref.read(recordControllerProvider.notifier);
    if (isTakeoffBoardCamera(state)) record.invalidateCameraCalibration();
    record.sendLevelAlert(moved);
    unawaited(_sendSnapshot());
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
    _onUltraWide = LensZoom.usesUltraWide(_currentZoom, hasUltraWide: _lenses.ultraWide != null);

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
        hasUltraWide: _lenses.ultraWide != null,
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
  Future<void> _setZoom(double zoom) async {
    if (_controller == null || _isReconfiguringCamera) return;
    final target = zoom.clamp(_minZoom, _maxZoom).toDouble();
    final record = ref.read(recordControllerProvider.notifier);
    record.invalidateCameraCalibration();
    record.setCameraZoom(target);
    setState(() => _currentZoom = target);
    notifyListeners();
    if (LensZoom.usesUltraWide(target, hasUltraWide: _lenses.ultraWide != null) != _onUltraWide) {
      await _reopenCamera();
      return;
    }
    try {
      await _applyZoom(target);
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

  /// Round button like the level's: green when every take also goes to Photos. A tap flips it and
  /// says what it now does, since the icon alone does not.
  Widget _buildKeepInPhotosButton() {
    final keep = ref.watch(keepTakesInPhotosProvider);
    return Tooltip(
      message: '每一趟都存一份到相簿',
      child: GestureDetector(
        onTap: () {
          final next = !keep;
          unawaited(ref.read(keepTakesInPhotosProvider.notifier).set(next));
          toastification.show(
            context: context,
            title: Text(
              next ? '每一趟都存一份到相簿：開' : '每一趟都存一份到相簿：關',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            description: Text(
              next ? '之後錄的每一趟都會另存到「照片」，上傳分析照常進行。每趟約數十 MB，請留意手機空間。' : '只有沒錄完整的那一趟會另存到相簿。',
            ),
            type: ToastificationType.info,
            style: ToastificationStyle.minimal,
            alignment: Alignment.bottomCenter,
            autoCloseDuration: const Duration(seconds: 4),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: keep ? const Color(0xFF00E676).withValues(alpha: 0.9) : Colors.black54,
            shape: BoxShape.circle,
          ),
          child: Icon(
            keep ? Icons.photo_library : Icons.photo_library_outlined,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildZoomPresetButton(double zoom) {
    final isSelected = LensZoom.isPreset(_currentZoom, zoom);
    return GestureDetector(
      onTap: isSelected ? null : () => _setZoom(zoom),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          '${zoom.toStringAsFixed(1)}x',
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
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
    notifyListeners();
  }

  void _reopenIfPending() {
    if (_isReopenPending) unawaited(_reopenCamera());
  }

  bool get _isCameraOpen {
    final camera = _controller;
    return camera != null && camera.value.isInitialized && !camera.value.hasError;
  }

  bool get _isPreviewAvailable => _isInitialized && _isCameraOpen;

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
    notifyListeners();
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
        .updateReadyStatus(cameraOpen && state.isPhysicallyReady && state.anchorIsSet);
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
      return await _stopWhenScheduled(recordController);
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
            _recordedFile = null;
            _isUploading = false;
          });
        }
        final camera = await _cameraReadyToRecord();
        if (!_isStillStarting) {
          unawaited(_unlockCaptureOrientation());
          return;
        }
        if (camera == null) {
          ref
              .read(recordControllerProvider.notifier)
              .reportRecordingFailure(
                '無法開始錄影：相機尚未完成初始化，請重新開啟相機後再試。',
                failure: RecordingFailure.startFailed,
              );
          return;
        }
        // Every phone waits for the same start time on the server clock, so the videos line up.
        final recordController = ref.read(recordControllerProvider.notifier);
        _startLateMs = null;
        _startCallMs = null;
        await recordController.waitForScheduledStart(isCancelled: () => !_isStillStarting);
        if (!_isStillStarting) {
          unawaited(_unlockCaptureOrientation());
          return;
        }
        try {
          final startCall = Stopwatch()..start();
          await _startCall.run(() => camera.startVideoRecording().timeout(_recordingStartTimeout));
          _startCallMs = startCall.elapsedMilliseconds;
          _startLateMs = recordController.msLate(recordController.scheduledStartTime);
          _levelShiftMonitor.startRecording(_latestLevel);
        } on TimeoutException {
          if (camera.value.isRecordingVideo) {
            unawaited(_stopRecordingAfterStartTimeout(camera));
          } else {
            unawaited(_unlockCaptureOrientation());
          }
          ref
              .read(recordControllerProvider.notifier)
              .reportRecordingFailure(
                '開始錄影超過 15 秒沒有回應，已停止等待，請重新錄影。',
                failure: RecordingFailure.startFailed,
              );
        } catch (e) {
          if (kDebugMode) print('錄影啟動失敗: $e');
          unawaited(_unlockCaptureOrientation());
          ref
              .read(recordControllerProvider.notifier)
              .reportRecordingFailure('無法開始錄影：$e', failure: RecordingFailure.startFailed);
        }
      } else if (next == RecordStatus.uploading) {
        final recordController = ref.read(recordControllerProvider.notifier);
        try {
          final file = await _stopAtScheduledTime(recordController);
          if (file == null) {
            recordController.reportRecordingFailure('無法停止錄影：沒有可處理的錄影檔，請重新錄影。');
            return;
          }
          if (mounted) {
            setState(() {
              _recordedFile = file;
            });
          }
          unawaited(_processUpload());
        } on TimeoutException {
          ref
              .read(recordControllerProvider.notifier)
              .reportRecordingFailure('停止錄影超過 30 秒沒有回應，沒有開始分析，請重新錄影。');
        } catch (e) {
          if (kDebugMode) print('錄影停止失敗: $e');
          ref.read(recordControllerProvider.notifier).reportRecordingFailure('無法停止錄影：$e');
        }
      } else if (next == RecordStatus.ready && prev == RecordStatus.uploading) {
        if (mounted) {
          setState(() {
            _isUploading = false;
            _recordedFile = null;
          });
        }
      }
    });
  }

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
      final state = ref.read(recordControllerProvider);
      final snapshot = state.stoppedRecording;
      if (snapshot != null) {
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

  Future<void> _processUpload() async {
    if (_recordedFile == null || _isUploading) return;

    final controller = ref.read(recordControllerProvider.notifier);
    // until the video is in the upload queue, a failure leaves the room without it
    var failure = RecordingFailure.notSaved;

    if (mounted) {
      setState(() {
        _isUploading = true;
      });
    }

    try {
      final initialState = ref.read(recordControllerProvider);
      if (kDebugMode) {
        print(
          '開始處理自動上傳: 相機 ${initialState.myCameraIndex != null ? initialState.myCameraIndex! + 1 : '未知'}',
        );
      }

      // 「每一趟都存一份到相簿」: before the upload queue (or the local stager) takes the file. Never
      // throws: a video Photos refuses waits in the App and is saved again later.
      if (!kIsWeb && ref.read(keepTakesInPhotosProvider)) {
        await photosBackup.save(_recordedFile!.path);
      }

      if (initialState.analysisMode == AnalysisMode.local) {
        final stagedPath = await createLocalVideoStager().stage(
          sourcePath: _recordedFile!.path,
          filename: _recordedFile!.name,
        );
        await controller.analyzeRecordedVideoLocally(stagedPath);
        return;
      }

      final snapshot = ref.read(recordControllerProvider).stoppedRecording;
      if (snapshot == null) throw Exception('找不到這次錄影的資料');
      final uploadFile = await _toUploadFile(_recordedFile!);
      // 先存進待上傳佇列再上傳：上傳失敗時影片留在佇列裡，可以重試或下載備份。
      final uploaded = await controller.queueRecording(uploadFile, snapshot, uploadNow: true);
      failure = RecordingFailure.uploadFailed;
      if (!uploaded) throw Exception('上傳失敗，影片已保留在待上傳佇列');

      if (kDebugMode) print('自動上傳完成: 相機 ${snapshot.cameraIndex + 1}');

      final finalState = ref.read(recordControllerProvider);
      controller.updateReadyStatus(finalState.isPhysicallyReady && finalState.anchorIsSet);

      if (mounted) {
        setState(() {
          _isUploading = false;
          _recordedFile = null; // Prevent re-uploading
        });
      }
    } catch (e) {
      if (kDebugMode) print('上傳過程發生錯誤: $e');
      controller.reportRecordingFailure('錄影分析無法開始：$e', failure: failure);
      if (mounted) {
        setState(() {
          _isUploading = false;
          _recordedFile = null;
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
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // _previewTimer?.cancel();
    _snapshotTimer?.cancel();
    _boardTimer?.cancel();
    unawaited(_levelSubscription?.cancel());
    final camera = _controller;
    if (!kIsWeb && camera != null && camera.value.isRecordingVideo) {
      unawaited(_rescueRecording(camera));
    } else {
      camera?.dispose();
    }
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

    // final state = ref.watch(recordControllerProvider);
    // if (state.role == RecordRole.slave && !_previewTimerStarted) {
    //   _previewTimerStarted = true;
    //   _startPreviewTimer();
    // } else if (state.role != RecordRole.slave && _previewTimerStarted) {
    //   _previewTimerStarted = false;
    //   _previewTimer?.cancel();
    // }

    if (!_isInitialized || _controller == null || !_controller!.value.isInitialized) {
      return const _CameraLoadingShimmer();
    }

    if (_isShowingFullscreen) {
      // 在進入全螢幕模式時，原位留白或顯示 Shimmer，避免兩個 CameraPreview 同時渲染
      return const _CameraLoadingShimmer();
    }

    return _buildCameraPreviewStack(isFullscreen: false);
  }

  void _enterFullscreen() async {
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
    ).push(MaterialPageRoute(builder: (context) => _FullScreenCameraDialog(cameraViewState: this)));

    if (!mounted) return;
    setState(() => _isShowingFullscreen = false);
    // the normal web view also needs a fresh camera element (after the take, if one started)
    if (kIsWeb) await _reopenCamera();
  }

  Widget _buildCameraPreviewStack({
    required bool isFullscreen,
    bool isAnchorMode = false,
    Widget? anchorOverlay,
    Uint8List? snapshotBytes,
  }) {
    final state = ref.watch(recordControllerProvider);
    final controller = ref.read(recordControllerProvider.notifier);

    // 錄影前的驗證邏輯
    final connectedCameraIndexes = state.members
        .map((m) => m.cameraIndex)
        .whereType<int>()
        .where((i) => i >= 0 && i < state.expectedCameraCount)
        .toSet();
    final areAllCamerasConnected =
        state.expectedCameraCount > 0 &&
        List.generate(
          state.expectedCameraCount,
          (i) => i,
        ).every((i) => connectedCameraIndexes.contains(i));

    final participatingMembers = state.members.where(
      (m) =>
          m.cameraIndex != null &&
          m.cameraIndex! >= 0 &&
          m.cameraIndex! < state.expectedCameraCount,
    );
    final isMasterCamera = state.isRecordingEnabled && state.myCameraIndex != null;
    final isMasterReady = !isMasterCamera || (state.isPhysicallyReady && state.anchorIsSet);
    final areAllParticipatingReady = isMasterReady && participatingMembers.every((m) => m.isReady);

    final Map<int, int> cameraIndexCounts = {};
    for (final m in participatingMembers) {
      final idx = m.cameraIndex!;
      cameraIndexCounts[idx] = (cameraIndexCounts[idx] ?? 0) + 1;
    }
    final duplicateCameraIndexes =
        cameraIndexCounts.entries.where((e) => e.value > 1).map((e) => e.key).toList()..sort();
    final hasDuplicateCameras = duplicateCameraIndexes.isNotEmpty;

    // 強制橫式顯示邏輯
    double rawRatio = _controller!.value.aspectRatio;
    double containerAspectRatio = rawRatio;
    int quarterTurns = 0;

    final orientation = MediaQuery.of(context).orientation;

    // 1. 確保外框容器永遠是橫式比例 (> 1)
    if (containerAspectRatio < 1) {
      containerAspectRatio = 1 / containerAspectRatio;
    }

    // 2. 決定是否旋轉內容
    if (orientation == Orientation.portrait && rawRatio < 1) {
      quarterTurns = 3; // 逆時針轉 90 度
    }

    Widget content = Stack(
      children: [
        AspectRatio(
          aspectRatio: containerAspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                key: isFullscreen ? _fullscreenPreviewKey : _pagePreviewKey,
                child: RotatedBox(quarterTurns: quarterTurns, child: CameraPreview(_controller!)),
              ),
              if (isAnchorMode && snapshotBytes != null)
                Positioned.fill(
                  child: RotatedBox(
                    quarterTurns: quarterTurns,
                    child: Image.memory(snapshotBytes, fit: BoxFit.cover),
                  ),
                ),
              // 如果有錨點層，直接放在這裡，確保座標與影像 1:1 對應
              if (anchorOverlay != null) anchorOverlay,
              // 即時偵測到的白色踏板框（跳遠）
              if (!isAnchorMode) const Positioned.fill(child: TakeoffBoardBoxOverlay()),
              // 已儲存的錨點一直留在畫面上（只畫在手機畫面，不會錄進影片），手機被碰到時一眼看出錨點跑掉
              if (!isAnchorMode && state.anchorResult != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: SavedAnchorOverlay(
                      points: [for (final p in state.anchorResult!.points) Offset(p.x, p.y)],
                    ),
                  ),
                ),
              // 電子水平儀層（在相機畫面上即時繪製水平線與俯仰角）
              if (!isAnchorMode) const Positioned.fill(child: CameraLevelOverlay()),
              if (!isAnchorMode && state.status == RecordStatus.recording)
                const Positioned.fill(child: IgnorePointer(child: _StartCountdownOverlay())),
            ],
          ),
        ),
        if (isFullscreen)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [ReconnectingBanner(), SittingOutBanner()],
            ),
          ),
        // 縮放控制拉桿（錨點模式時隱藏）
        if (!isAnchorMode &&
            state.status != RecordStatus.recording &&
            state.status != RecordStatus.uploading &&
            _maxZoom > _minZoom)
          Positioned(
            left: 16,
            bottom: 24,
            top: 24,
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: SizedBox(
                        width: 200,
                        child: Slider(
                          value: _currentZoom,
                          min: _minZoom,
                          max: _maxZoom,
                          activeColor: Colors.white,
                          inactiveColor: Colors.white30,
                          onChangeStart: (_) => controller.invalidateCameraCalibration(),
                          onChanged: (value) async {
                            setState(() {
                              _currentZoom = value;
                            });
                            notifyListeners();
                            // live on the open lens; across 1x the other lens opens on letting go
                            final sameLens =
                                LensZoom.usesUltraWide(
                                  value,
                                  hasUltraWide: _lenses.ultraWide != null,
                                ) ==
                                _onUltraWide;
                            try {
                              if (_controller != null && sameLens) await _applyZoom(value);
                            } catch (e) {
                              if (kDebugMode) print('無法設定縮放倍率: $e');
                            }
                          },
                          onChangeEnd: _setZoom,
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_currentZoom.toStringAsFixed(1)}x',
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        // 底部倍率按鈕（照內建相機：0.5x 超廣角、1.0x 主鏡頭、2.0x 主鏡頭放大；錨點模式時隱藏）
        if (!isAnchorMode &&
            state.status != RecordStatus.recording &&
            state.status != RecordStatus.uploading &&
            _maxZoom > _minZoom)
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final preset in LensZoom.presets(
                      hasUltraWide: _lenses.ultraWide != null,
                      maxZoom: _maxZoom,
                    ))
                      _buildZoomPresetButton(preset),
                  ],
                ),
              ),
            ),
          ),
        // 右上角功能按鈕組（電子水平儀開關、全螢幕切換）（錨點模式時隱藏）
        if (!isAnchorMode)
          Positioned(
            top: 16,
            right: 16,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 本機待上傳佇列（全螢幕時也看得到）
                if (UploadQueueBadge.isVisible(state)) ...[
                  UploadQueueBadge(state: state),
                  const SizedBox(width: 8),
                ],
                // 每一趟都存一份到相簿（只有 App；預設關）
                if (!kIsWeb) ...[_buildKeepInPhotosButton(), const SizedBox(width: 8)],
                // 電子水平儀開關
                Tooltip(
                  message: context.l10n.levelIndicator,
                  child: GestureDetector(
                    onTap: () {
                      final isEnabled = ref.read(showCameraLevelProvider);
                      ref.read(showCameraLevelProvider.notifier).state = !isEnabled;
                      CameraLevelHelper.instance.requestPermission();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: ref.watch(showCameraLevelProvider)
                            ? const Color(0xFF00E676).withValues(alpha: 0.9)
                            : Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.screen_rotation_alt,
                        color: ref.watch(showCameraLevelProvider) ? Colors.black87 : Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: isFullscreen
                      ? () => Navigator.of(context, rootNavigator: true).pop()
                      : _enterFullscreen,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: Icon(
                      isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // 全螢幕模式下的主控端開始/結束錄影按鈕（錨點模式時隱藏）
        if (!isAnchorMode && isFullscreen && state.role == RecordRole.master)
          Positioned(
            bottom: 24,
            right: 24,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: state.status == RecordStatus.recording ? Colors.black : Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: () {
                if (state.status == RecordStatus.recording) {
                  controller.stopRecording();
                } else {
                  // 開始錄影前的檢查
                  if (state.runnerId == null) {
                    toastification.show(
                      context: context,
                      title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
                      description: Text(context.l10n.pleaseSelectRunnerToRecord),
                      type: ToastificationType.error,
                      style: ToastificationStyle.minimal,
                      alignment: Alignment.bottomCenter,
                      autoCloseDuration: const Duration(seconds: 4),
                    );
                    return;
                  }
                  if (hasDuplicateCameras) {
                    final duplicateNames = duplicateCameraIndexes
                        .map((i) => '${context.l10n.camera} ${i + 1}')
                        .join('、');
                    toastification.show(
                      context: context,
                      title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
                      description: Text(context.l10n.duplicateCameraPositionError(duplicateNames)),
                      type: ToastificationType.error,
                      style: ToastificationStyle.minimal,
                      alignment: Alignment.bottomCenter,
                      autoCloseDuration: const Duration(seconds: 4),
                    );
                    return;
                  }
                  if (!areAllCamerasConnected) {
                    toastification.show(
                      context: context,
                      title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
                      description: Text(
                        context.l10n.camerasNotAllConnected(
                          connectedCameraIndexes.length,
                          state.expectedCameraCount,
                        ),
                      ),
                      type: ToastificationType.error,
                      style: ToastificationStyle.minimal,
                      alignment: Alignment.bottomCenter,
                      autoCloseDuration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  if (!areAllParticipatingReady) {
                    final isMasterNotReady =
                        isMasterCamera && (!state.isPhysicallyReady || !state.anchorIsSet);
                    final notReadySlaves = participatingMembers
                        .where((m) => !m.isReady && !(m.isMaster && isMasterCamera))
                        .toList();
                    final masterNotReadyMsg = !state.isPhysicallyReady && !state.anchorIsSet
                        ? '${context.l10n.orientationLandscapeRequired}\n${context.l10n.pleaseSetAnchorFullscreen}'
                        : (!state.isPhysicallyReady
                              ? context.l10n.orientationLandscapeRequired
                              : context.l10n.pleaseSetAnchorFullscreen);

                    final String warningMsg;
                    if (notReadySlaves.isNotEmpty) {
                      final cameraNames = notReadySlaves
                          .map((m) => '${context.l10n.camera} ${(m.cameraIndex ?? 0) + 1}')
                          .join('、');
                      warningMsg = isMasterNotReady
                          ? '$masterNotReadyMsg\n${context.l10n.slavesNotReadyWarning(cameraNames)}'
                          : context.l10n.slavesNotReadyWarning(cameraNames);
                    } else {
                      warningMsg = masterNotReadyMsg;
                    }

                    controller.notifyNotReady();

                    toastification.show(
                      context: context,
                      title: const Text('Warning', style: TextStyle(fontWeight: FontWeight.bold)),
                      description: Text(warningMsg),
                      type: ToastificationType.warning,
                      style: ToastificationStyle.minimal,
                      alignment: Alignment.bottomCenter,
                      autoCloseDuration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  controller.startRecording();
                }
                notifyListeners();
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    state.status == RecordStatus.recording ? Icons.stop : Icons.fiber_manual_record,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    state.status == RecordStatus.recording
                        ? context.l10n.stopRecording
                        : context.l10n.startRecording,
                  ),
                ],
              ),
            ),
          ),
        if (_isUploading)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: isFullscreen ? BorderRadius.zero : BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(height: 8),
                  Text(context.l10n.autoUploading, style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
        if (orientation == Orientation.portrait)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: isFullscreen ? BorderRadius.zero : BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.screen_rotation, color: Colors.white, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.pleaseHoldDeviceHorizontally,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        shadows: [Shadow(blurRadius: 4, color: Colors.black, offset: Offset(0, 2))],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // 錨點狀態 badge（僅非全螢幕），位置與右上角控制圖示（top: 16）保持一致對齊
        if (!isFullscreen)
          Positioned(
            top: 16,
            left: 16,
            child: GestureDetector(
              onTap: _enterFullscreen, // 引導進入全螢幕設定
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: state.anchorIsSet
                      ? const Color(0xFF00BFA5).withValues(alpha: 0.9)
                      : Colors.deepOrange.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: state.anchorIsSet ? const Color(0xFF00BFA5) : Colors.deepOrangeAccent,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      state.anchorIsSet ? Icons.my_location : Icons.warning_amber_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      state.anchorIsSet
                          ? context.l10n.anchorSet
                          : context.l10n.pleaseSetAnchorFullscreen,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'NotoSansTC',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // 白色踏板偵測結果（跳遠，錨點設定後），在錨點 badge 下方
        if (!isFullscreen)
          Positioned(top: 64, left: 16, child: TakeoffBoardBadge(previewKey: _pagePreviewKey)),
      ],
    );

    if (isFullscreen) {
      return content;
    }

    return ClipRRect(borderRadius: BorderRadius.circular(16), child: content);
  }
}

class _FullScreenCameraDialog extends ConsumerStatefulWidget {
  final _RecordCameraViewState cameraViewState;

  const _FullScreenCameraDialog({required this.cameraViewState});

  @override
  ConsumerState<_FullScreenCameraDialog> createState() => _FullScreenCameraDialogState();
}

// ── Anchor overlay constants ────────────────────────────────────
List<String> _getAnchorLabels(BuildContext context) {
  final l10n = context.l10n;
  return [l10n.point1, l10n.point2, l10n.point3, l10n.point4, l10n.point5, l10n.point6];
}

const _kAnchorColors = [
  Color(0xFF4FC3F7),
  Color(0xFF81C784),
  Color(0xFFFFB74D),
  Color(0xFFE57373),
  Color(0xFFCE93D8),
  Color(0xFFFFCC80),
];
const _kAnchorHitRadius = 12.0;
const _kAnchorMagRadius = 60.0;
const _kAnchorMagZoom = 2.8;

class _FullScreenCameraDialogState extends ConsumerState<_FullScreenCameraDialog> {
  // ── Camera state listener ───────────────────────────────────
  void _handleStateChange() {
    if (mounted) setState(() {});
  }

  // ── Anchor mode state ───────────────────────────────────────
  bool _anchorMode = false;
  final List<Offset> _pts = []; // normalised 0–1
  double _t5 = 0.5;
  double _t6 = 0.5;
  int? _draggingIdx;
  Offset? _magPos;
  Offset? _pendingTapNorm;
  int? _selectedActivePointIdx;
  Offset? _panStartTouchNorm;
  Offset? _panStartAnchorPos;

  // Cached image size (set in LayoutBuilder inside the anchor overlay)
  double _imgW = 1.0;
  double _imgH = 1.0;

  // Distance text controllers
  final _topCtrl = TextEditingController();
  final _botCtrl = TextEditingController();
  final _widthCtrl = TextEditingController();
  // Long jump, pit camera: this site's take-off line to sand-pit distance (blank = 2.0 m).
  final _boardCtrl = TextEditingController();

  // Snapshot taken when entering anchor mode (for magnifier)
  Uint8List? _snapshotBytes;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    widget.cameraViewState.addListener(_handleStateChange);

    // Pre-load existing anchor if already set
    final existing = ref.read(recordControllerProvider).anchorResult;
    if (existing != null) {
      _pts.addAll(existing.points.map((p) => Offset(p.x, p.y)));
      _topCtrl.text = existing.leftToMidDistanceM.toString();
      _botCtrl.text = existing.midToRightDistanceM.toString();
      _widthCtrl.text = existing.runwayWidthM.toString();
      _boardCtrl.text = existing.boardOffsetM?.toString() ?? '';
      _selectedActivePointIdx = null;

      if (_pts.length == 6) {
        final A5 = _pts[0];
        final B5 = _pts[1];
        final P5 = _pts[4];
        final AB5 = B5 - A5;
        final AP5 = P5 - A5;
        final lenSq5 = AB5.dx * AB5.dx + AB5.dy * AB5.dy;
        _t5 = lenSq5 > 0 ? ((AP5.dx * AB5.dx + AP5.dy * AB5.dy) / lenSq5).clamp(0.0, 1.0) : 0.5;

        final A6 = _pts[3];
        final B6 = _pts[2];
        final P6 = _pts[5];
        final AB6 = B6 - A6;
        final AP6 = P6 - A6;
        final lenSq6 = AB6.dx * AB6.dx + AB6.dy * AB6.dy;
        _t6 = lenSq6 > 0 ? ((AP6.dx * AB6.dx + AP6.dy * AB6.dy) / lenSq6).clamp(0.0, 1.0) : 0.5;
      } else if (_pts.length == 4) {
        final tm = Offset((_pts[0].dx + _pts[1].dx) / 2, (_pts[0].dy + _pts[1].dy) / 2);
        final bm = Offset((_pts[2].dx + _pts[3].dx) / 2, (_pts[2].dy + _pts[3].dy) / 2);
        _pts.add(tm);
        _pts.add(bm);
        _t5 = 0.5;
        _t6 = 0.5;
      }
    }
  }

  @override
  void dispose() {
    widget.cameraViewState.removeListener(_handleStateChange);
    _topCtrl.dispose();
    _botCtrl.dispose();
    _widthCtrl.dispose();
    _boardCtrl.dispose();
    final controller = widget.cameraViewState._controller;
    if (controller != null && controller.value.isInitialized) {
      try {
        controller.resumePreview();
      } catch (e) {
        if (kDebugMode) print('無法恢復相機預覽: $e');
      }
    }
    super.dispose();
  }

  // ── Anchor helpers ──────────────────────────────────────────
  bool get _full => _pts.length >= 4;
  int get _nextIdx => _pts.length;

  Offset _norm(Offset local) =>
      Offset((local.dx / _imgW).clamp(0.0, 1.0), (local.dy / _imgH).clamp(0.0, 1.0));

  bool _isMobile(BuildContext context) {
    final isMobilePlatform =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final isShortScreen = MediaQuery.of(context).size.shortestSide < 600;
    return isMobilePlatform || isShortScreen;
  }

  void _updatePointPosition(int idx, Offset norm) {
    if (idx < 4) {
      if (idx < _pts.length) {
        _pts[idx] = norm;
      } else {
        while (_pts.length < idx) {
          _pts.add(norm);
        }
        _pts.add(norm);
      }
      if (_pts.length == 4) {
        final tm = Offset((_pts[0].dx + _pts[1].dx) / 2, (_pts[0].dy + _pts[1].dy) / 2);
        final bm = Offset((_pts[2].dx + _pts[3].dx) / 2, (_pts[2].dy + _pts[3].dy) / 2);
        _pts.add(tm);
        _pts.add(bm);
        _t5 = 0.5;
        _t6 = 0.5;
      } else if (_pts.length == 6) {
        _pts[4] = _pts[0] + (_pts[1] - _pts[0]) * _t5;
        _pts[5] = _pts[3] + (_pts[2] - _pts[3]) * _t6;
      }
    } else if (idx == 4 && _pts.length == 6) {
      final A = _pts[0];
      final B = _pts[1];
      final AB = B - A;
      final AP = norm - A;
      final abLenSq = AB.dx * AB.dx + AB.dy * AB.dy;
      double t = 0.5;
      if (abLenSq > 0) {
        t = (AP.dx * AB.dx + AP.dy * AB.dy) / abLenSq;
        t = t.clamp(0.0, 1.0);
      }
      _t5 = t;
      _pts[4] = A + AB * t;
    } else if (idx == 5 && _pts.length == 6) {
      final A = _pts[3];
      final B = _pts[2];
      final AB = B - A;
      final AP = norm - A;
      final abLenSq = AB.dx * AB.dx + AB.dy * AB.dy;
      double t = 0.5;
      if (abLenSq > 0) {
        t = (AP.dx * AB.dx + AP.dy * AB.dy) / abLenSq;
        t = t.clamp(0.0, 1.0);
      }
      _t6 = t;
      _pts[5] = A + AB * t;
    }
  }

  int? _nearestIdx(Offset normPos) {
    int? best;
    double bestDist = double.infinity;
    for (int i = 0; i < _pts.length; i++) {
      final dx = (normPos.dx - _pts[i].dx) * _imgW;
      final dy = (normPos.dy - _pts[i].dy) * _imgH;
      final d = dx * dx + dy * dy;
      if (d < _kAnchorHitRadius * _kAnchorHitRadius && d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  bool get _canConfirm => _full;

  Future<void> _showDistanceInputDialog(BuildContext context) async {
    final l10n = context.l10n;
    final formKey = GlobalKey<FormState>();
    final topTextCtrl = TextEditingController(
      text: _topCtrl.text.isNotEmpty ? _topCtrl.text : '10.0',
    );
    final botTextCtrl = TextEditingController(
      text: _botCtrl.text.isNotEmpty ? _botCtrl.text : '10.0',
    );
    final widthTextCtrl = TextEditingController(text: _widthCtrl.text);
    final boardTextCtrl = TextEditingController(text: _boardCtrl.text);
    final asksBoardOffset = isTakeoffBoardCamera(ref.read(recordControllerProvider));

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.white12),
          ),
          title: Row(
            children: [
              const Icon(Icons.straighten, color: Color(0xFF00BFA5), size: 22),
              const SizedBox(width: 8),
              Text(
                l10n.distanceDialogTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.distanceDialogSubtitle,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  // Left-to-Mid
                  TextFormField(
                    controller: topTextCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: l10n.distanceLeftToCenter,
                      labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                      suffixText: 'm',
                      suffixStyle: const TextStyle(color: Colors.white60),
                      prefixIcon: Icon(Icons.square, size: 12, color: _kAnchorColors[0]),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF00BFA5)),
                      ),
                    ),
                    validator: (val) {
                      final n = double.tryParse(val?.trim() ?? '');
                      if (n == null || n <= 0) return l10n.distanceInvalidPrompt;
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  // Mid-to-Right
                  TextFormField(
                    controller: botTextCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: l10n.distanceCenterToRight,
                      labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                      suffixText: 'm',
                      suffixStyle: const TextStyle(color: Colors.white60),
                      prefixIcon: Icon(Icons.square, size: 12, color: _kAnchorColors[4]),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF00BFA5)),
                      ),
                    ),
                    validator: (val) {
                      final n = double.tryParse(val?.trim() ?? '');
                      if (n == null || n <= 0) return l10n.distanceInvalidPrompt;
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: widthTextCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: l10n.runwayWidth,
                      labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                      suffixText: 'm',
                      suffixStyle: const TextStyle(color: Colors.white60),
                      prefixIcon: const Icon(
                        Icons.compare_arrows,
                        size: 18,
                        color: Color(0xFF81C784),
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF00BFA5)),
                      ),
                    ),
                    validator: (val) {
                      final n = double.tryParse(val?.trim() ?? '');
                      if (n == null || n <= 0) {
                        return l10n.distanceInvalidPrompt;
                      }
                      return null;
                    },
                  ),
                  if (asksBoardOffset) ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: boardTextCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: l10n.boardOffsetDistance,
                        labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                        hintText: '2.00',
                        hintStyle: const TextStyle(color: Colors.white24),
                        helperText: l10n.boardOffsetHint,
                        helperMaxLines: 2,
                        helperStyle: const TextStyle(color: Colors.white54, fontSize: 11),
                        suffixText: 'm',
                        suffixStyle: const TextStyle(color: Colors.white60),
                        prefixIcon: const Icon(Icons.flag_outlined, size: 18, color: Colors.white),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white24),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white24),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF00BFA5)),
                        ),
                      ),
                      validator: (val) =>
                          parseBoardOffsetM(val ?? '').valid ? null : l10n.boardOffsetInvalidPrompt,
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: Text(l10n.cancel, style: const TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  _topCtrl.text = topTextCtrl.text.trim();
                  _botCtrl.text = botTextCtrl.text.trim();
                  _widthCtrl.text = widthTextCtrl.text.trim();
                  _boardCtrl.text = asksBoardOffset ? boardTextCtrl.text.trim() : '';
                  Navigator.of(dialogCtx).pop(true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00BFA5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(l10n.applyAndSave, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    topTextCtrl.dispose();
    botTextCtrl.dispose();
    widthTextCtrl.dispose();
    boardTextCtrl.dispose();

    if (confirmed == true) {
      _saveAnchorResult();
    }
  }

  void _saveAnchorResult() {
    final result = AnchorResult(
      points: _pts.map((o) => AnchorPoint(o.dx, o.dy)).toList(),
      leftToMidDistanceM: double.parse(_topCtrl.text),
      midToRightDistanceM: double.parse(_botCtrl.text),
      runwayWidthM: double.parse(_widthCtrl.text),
      boardOffsetM: parseBoardOffsetM(_boardCtrl.text).metres,
    );
    ref.read(recordControllerProvider.notifier).setAnchor(result);
    // Look for candidates in the actual video framing after the preview has resumed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.cameraViewState._checkBoardLive());
    });
    setState(() => _anchorMode = false);
    final controller = widget.cameraViewState._controller;
    if (controller != null && controller.value.isInitialized) {
      try {
        controller.resumePreview();
      } catch (e) {
        if (kDebugMode) print('無法恢復相機預覽: $e');
      }
    }
  }

  void _confirmAnchor() {
    _showDistanceInputDialog(context);
  }

  void _enterAnchorMode() async {
    if (_isCapturing) return;

    // Pre-load current anchor if any
    final existing = ref.read(recordControllerProvider).anchorResult;

    setState(() => _isCapturing = true);

    try {
      // 1. Take a snapshot of the current view for the magnifier
      final xFile = await widget.cameraViewState._controller?.takePicture();
      final bytes = await xFile?.readAsBytes();

      if (mounted) {
        setState(() {
          _pts.clear();
          if (existing != null) {
            _pts.addAll(existing.points.map((p) => Offset(p.x, p.y)));
            _topCtrl.text = existing.leftToMidDistanceM.toString();
            _botCtrl.text = existing.midToRightDistanceM.toString();
            _widthCtrl.text = existing.runwayWidthM.toString();
            _boardCtrl.text = existing.boardOffsetM?.toString() ?? '';
          } else {
            _topCtrl.clear();
            _botCtrl.clear();
            _widthCtrl.clear();
            _boardCtrl.clear();
          }
          _snapshotBytes = bytes;
          _anchorMode = true;
          _isCapturing = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print('擷取設定錨點預覽圖失敗: $e');
      if (mounted) {
        setState(() {
          _anchorMode = true; // Still enter mode even if snapshot fails
          _isCapturing = false;
        });
      }
    }
  }

  void _recaptureSnapshot() async {
    if (_isCapturing) return;
    setState(() => _isCapturing = true);

    try {
      final xFile = await widget.cameraViewState._controller?.takePicture();
      final bytes = await xFile?.readAsBytes();
      if (mounted && bytes != null) {
        setState(() {
          _snapshotBytes = bytes;
          _isCapturing = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print('重新擷取設定錨點預覽圖失敗: $e');
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  // ── Gesture handlers ────────────────────────────────────────
  void _onTapDown(TapDownDetails d) {
    _pendingTapNorm = _norm(d.localPosition);
  }

  void _onTap() {
    final pos = _pendingTapNorm;
    _pendingTapNorm = null;
    if (pos == null) return;

    if (_isMobile(context) && _selectedActivePointIdx != null) {
      setState(() {
        final idx = _selectedActivePointIdx!;
        _updatePointPosition(idx, pos);
        if (_pts.length < 4) {
          _selectedActivePointIdx = _pts.length;
        }
      });
    } else {
      if (_full) return;
      if (_nearestIdx(pos) != null) return;
      setState(() {
        _pts.add(pos);
        if (_pts.length == 4) {
          final tm = Offset((_pts[0].dx + _pts[1].dx) / 2, (_pts[0].dy + _pts[1].dy) / 2);
          final bm = Offset((_pts[2].dx + _pts[3].dx) / 2, (_pts[2].dy + _pts[3].dy) / 2);
          _pts.add(tm);
          _pts.add(bm);
          _t5 = 0.5;
          _t6 = 0.5;
        }
      });
    }
  }

  void _onPanStart(DragStartDetails d) {
    if (_pts.isEmpty && !_isMobile(context)) return;
    final touchNorm = _norm(d.localPosition);
    _panStartTouchNorm = touchNorm;

    if (_isMobile(context) && _selectedActivePointIdx != null) {
      final idx = _selectedActivePointIdx!;
      setState(() {
        if (idx < _pts.length) {
          _panStartAnchorPos = _pts[idx];
          _draggingIdx = idx;
          _magPos = _pts[idx];
        } else {
          _updatePointPosition(idx, touchNorm);
          _panStartAnchorPos = _pts[idx];
          _draggingIdx = idx;
          _magPos = _pts[idx];
        }
      });
    } else {
      final idx = _nearestIdx(touchNorm);
      if (idx != null) {
        setState(() {
          _panStartAnchorPos = _pts[idx];
          _draggingIdx = idx;
          _magPos = _pts[idx];
          if (_isMobile(context)) {
            _selectedActivePointIdx = idx;
          }
        });
      }
    }
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_draggingIdx == null || _panStartTouchNorm == null || _panStartAnchorPos == null) return;
    final currentTouch = _norm(d.localPosition);
    final delta = currentTouch - _panStartTouchNorm!;
    final newPos = Offset(
      (_panStartAnchorPos!.dx + delta.dx).clamp(0.0, 1.0),
      (_panStartAnchorPos!.dy + delta.dy).clamp(0.0, 1.0),
    );
    setState(() {
      _updatePointPosition(_draggingIdx!, newPos);
      _magPos = _pts[_draggingIdx!];
    });
  }

  void _onPanEnd(DragEndDetails _) {
    setState(() {
      _draggingIdx = null;
      _magPos = null;
      _panStartTouchNorm = null;
      _panStartAnchorPos = null;
    });
  }

  // ── Build ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    ref.listen(recordControllerProvider.select((s) => s.status), (prev, next) {
      if (next == RecordStatus.idle || next == RecordStatus.connecting) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    });

    ref.listen(recordControllerProvider.select((s) => s.roomId), (prev, next) {
      if (next == null) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    });

    ref.watch(recordControllerProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 影像本體
          Center(
            child: RepaintBoundary(
              // the camera is let go while the App is in the background (see didChangeAppLifecycleState)
              child: widget.cameraViewState._isPreviewAvailable
                  ? widget.cameraViewState._buildCameraPreviewStack(
                      isFullscreen: true,
                      isAnchorMode: _anchorMode,
                      anchorOverlay: _anchorMode ? _buildAnchorOverlay() : null,
                      snapshotBytes: _snapshotBytes,
                    )
                  : const _CameraLoadingShimmer(),
            ),
          ),

          // 切換按鈕（當不在錨點模式時顯示）
          if (!_anchorMode)
            _isCapturing
                ? const Positioned(
                    top: 16,
                    left: 16,
                    child: SafeArea(child: CircularProgressIndicator(color: Colors.white)),
                  )
                : _buildAnchorToggleButton(),
          if (!_anchorMode)
            Positioned(
              top: 64,
              left: 16,
              child: SafeArea(
                child: TakeoffBoardBadge(previewKey: widget.cameraViewState._fullscreenPreviewKey),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAnchorToggleButton() {
    final l10n = context.l10n;
    final isSet = ref.watch(recordControllerProvider.select((s) => s.anchorIsSet));
    return Positioned(
      top: 16,
      left: 16,
      child: SafeArea(
        child: GestureDetector(
          onTap: _enterAnchorMode,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSet ? const Color(0xFF00BFA5).withValues(alpha: 0.85) : Colors.black54,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isSet ? const Color(0xFF00BFA5) : Colors.white24,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSet ? Icons.my_location : Icons.location_off_outlined,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  isSet ? l10n.anchorSet : l10n.setAnchor,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnchorOverlay() {
    final labels = _getAnchorLabels(context);
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (_, constraints) {
          _imgW = constraints.maxWidth;
          _imgH = constraints.maxHeight;

          return GestureDetector(
            onTapDown: _onTapDown,
            onTap: _onTap,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            child: Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: Stack(
                children: [
                  // ── Quadrilateral ──────────────────────────
                  if (_pts.length >= 2)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _AnchorQuadPainter(
                          points: _pts,
                          width: _imgW,
                          height: _imgH,
                          draggingIdx: _draggingIdx,
                        ),
                      ),
                    ),

                  // ── Anchor markers ─────────────────────────
                  ..._pts.asMap().entries.map((e) {
                    final i = e.key;
                    final pt = e.value;
                    final isDragging = i == _draggingIdx;
                    final isActive = _isMobile(context) && i == _selectedActivePointIdx;
                    return Positioned(
                      left: pt.dx * _imgW,
                      top: pt.dy * _imgH,
                      child: _AnchorMarkerOverlay(
                        label: labels[i],
                        color: _kAnchorColors[i],
                        index: i + 1,
                        isDragging: isDragging,
                        isActive: isActive,
                      ),
                    );
                  }),

                  // ── Next-point badge（獨立 widget 持有動畫，不影響父層 build）
                  if (!_full && _draggingIdx == null)
                    Positioned(
                      top: 20,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: _PulsingBadge(
                          color: _kAnchorColors[_nextIdx],
                          label: labels[_nextIdx],
                        ),
                      ),
                    ),

                  // ── Re-capture snapshot button (top right) ────────
                  Positioned(
                    top: 16,
                    right: 16,
                    child: IgnorePointer(
                      ignoring: _draggingIdx != null,
                      child: AnimatedOpacity(
                        opacity: _draggingIdx != null ? 0.08 : 1.0,
                        duration: const Duration(milliseconds: 150),
                        child: SafeArea(
                          child: InkWell(
                            onTap: _isCapturing ? null : _recaptureSnapshot,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _isCapturing
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.camera_alt_outlined,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _isCapturing ? '...' : '📷',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Magnifier ──────────────────────────────
                  if (_draggingIdx != null && _magPos != null) _buildMagnifier(),

                  // ── Action bar & Anchor point buttons (bottom) ────────────────────
                  Positioned(
                    bottom: 16,
                    left: 12,
                    right: 12,
                    child: IgnorePointer(
                      ignoring: _draggingIdx != null,
                      child: AnimatedOpacity(
                        opacity: _draggingIdx != null ? 0.08 : 1.0,
                        duration: const Duration(milliseconds: 150),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isMobile(context)) ...[
                              _buildAnchorPointButtons(),
                              const SizedBox(height: 8),
                            ],
                            _buildActionBar(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMagnifier() {
    final norm = _magPos!;
    final cx = norm.dx * _imgW;
    final cy = norm.dy * _imgH;
    const r = _kAnchorMagRadius;
    const zoom = _kAnchorMagZoom;

    double left = cx - r;
    double top = cy - r * 2.4 - 10;
    left = left.clamp(0.0, _imgW - r * 2);
    top = top.clamp(0.0, _imgH - r * 2);

    final tx = r - cx * zoom;
    final ty = r - cy * zoom;
    final dragColor = _kAnchorColors[_draggingIdx!];

    return Positioned(
      left: left,
      top: top,
      child: Container(
        width: r * 2,
        height: r * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: dragColor, width: 2.5),
          boxShadow: [
            BoxShadow(color: dragColor.withValues(alpha: 0.45), blurRadius: 14, spreadRadius: 3),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // ── Background snapshot ────────────────────────
            if (_snapshotBytes != null)
              Positioned(
                left: tx,
                top: ty,
                width: _imgW * zoom,
                height: _imgH * zoom,
                child: Image.memory(
                  _snapshotBytes!,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
              )
            else
              Container(color: Colors.black87),

            // ── Crosshair and markers ──────────────────────
            Positioned.fill(
              child: CustomPaint(
                painter: _LiveMagnifierPainter(
                  normPos: norm,
                  imgW: _imgW,
                  imgH: _imgH,
                  zoom: zoom,
                  tx: tx,
                  ty: ty,
                  points: _pts,
                  draggingIdx: _draggingIdx!,
                  color: dragColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBar() {
    final l10n = context.l10n;
    return Row(
      children: [
        // Cancel
        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              _anchorMode = false;
              _draggingIdx = null;
              _magPos = null;
            });
            final controller = widget.cameraViewState._controller;
            if (controller != null && controller.value.isInitialized) {
              try {
                controller.resumePreview();
              } catch (e) {
                if (kDebugMode) print('無法恢復相機預覽: $e');
              }
            }
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white70,
            side: const BorderSide(color: Colors.white30),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.close, size: 14),
          label: Text(l10n.cancel, style: const TextStyle(fontSize: 12)),
        ),
        const SizedBox(width: 6),
        // Undo
        OutlinedButton.icon(
          onPressed: _pts.isEmpty
              ? null
              : () => setState(() {
                  if (_pts.length == 6) {
                    _pts.removeRange(3, 6);
                  } else {
                    _pts.removeLast();
                  }
                  _selectedActivePointIdx = _pts.length;
                }),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white38,
            backgroundColor: _pts.isNotEmpty
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.03),
            disabledBackgroundColor: Colors.white.withValues(alpha: 0.03),
            side: BorderSide(color: _pts.isNotEmpty ? Colors.white38 : Colors.white12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.undo, size: 14),
          label: Text(l10n.undo, style: const TextStyle(fontSize: 12)),
        ),
        const SizedBox(width: 6),
        // Reset
        OutlinedButton.icon(
          onPressed: _pts.isEmpty
              ? null
              : () => setState(() {
                  _pts.clear();
                  _selectedActivePointIdx = 0;
                }),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white38,
            backgroundColor: _pts.isNotEmpty
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.03),
            disabledBackgroundColor: Colors.white.withValues(alpha: 0.03),
            side: BorderSide(color: _pts.isNotEmpty ? Colors.white38 : Colors.white12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.refresh, size: 14),
          label: Text(l10n.clear, style: const TextStyle(fontSize: 12)),
        ),
        const Spacer(),
        // Confirm
        ElevatedButton.icon(
          onPressed: _canConfirm ? _confirmAnchor : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00BFA5),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFF00BFA5).withValues(alpha: 0.22),
            disabledForegroundColor: Colors.white.withValues(alpha: 0.45),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(
                color: _canConfirm
                    ? Colors.transparent
                    : const Color(0xFF00BFA5).withValues(alpha: 0.35),
              ),
            ),
          ),
          icon: const Icon(Icons.check_circle_outline, size: 16),
          label: Text(
            l10n.confirmAnchor,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildAnchorPointButton(int i) {
    final labels = _getAnchorLabels(context);
    final isSet = i < _pts.length;
    final isActive = _selectedActivePointIdx == i;
    final color = _kAnchorColors[i];
    final isAvailable = i < 4 || _pts.length == 6;

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.35,
      child: InkWell(
        onTap: isAvailable
            ? () {
                setState(() {
                  _selectedActivePointIdx = i;
                });
              }
            : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: isActive
                ? color.withValues(alpha: 0.35)
                : (isSet ? color.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.04)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive ? color : (isSet ? color.withValues(alpha: 0.5) : Colors.white12),
              width: isActive ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSet ? color : Colors.transparent,
                  border: Border.all(
                    color: isSet ? Colors.white : color.withValues(alpha: 0.7),
                    width: 1.0,
                  ),
                ),
                alignment: Alignment.center,
                child: isSet
                    ? const Icon(Icons.check, size: 8, color: Colors.white)
                    : Text(
                        '${i + 1}',
                        style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  labels[i],
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isActive ? Colors.white : (isSet ? Colors.white70 : Colors.white38),
                    fontSize: 10.5,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnchorPointButtons() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        spacing: 4,
        children: List.generate(6, (i) => Expanded(child: _buildAnchorPointButton(i))),
      ),
    );
  }
}

/// Until the room's common start time comes (about 2 s after the host presses start), shows how
/// many seconds are left, so nobody takes off before the cameras are filming; beeps each second and
/// plays a start tone with a vibration when filming starts (see CountdownCues).
class _StartCountdownOverlay extends ConsumerStatefulWidget {
  const _StartCountdownOverlay();

  @override
  ConsumerState<_StartCountdownOverlay> createState() => _StartCountdownOverlayState();
}

class _StartCountdownOverlayState extends ConsumerState<_StartCountdownOverlay> {
  Timer? _ticker;
  final CountdownCues _cues = CountdownCues();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _onTick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTick());
  }

  void _onTick() {
    if (!mounted) return;
    final remaining = _remaining();
    if (remaining != null) unawaited(CountdownSound.play(_cues.next(remaining)));
    if (remaining == null || remaining <= Duration.zero) _ticker?.cancel();
    setState(() {});
  }

  Duration? _remaining() {
    final recordController = ref.read(recordControllerProvider.notifier);
    return recordController.scheduledStartTime?.difference(recordController.serverNow());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _remaining();
    if (remaining == null || remaining <= Duration.zero) {
      return const SizedBox.shrink();
    }
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$seconds 秒後開始錄影',
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _CameraLoadingShimmer extends StatelessWidget {
  const _CameraLoadingShimmer();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9, // 使用普遍的橫向比例，與初始化後的預期比例一致
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Shimmer.fromColors(
              baseColor: Theme.of(context).primaryColorDark.withValues(alpha: 0.3),
              highlightColor: Colors.white,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ),
            LoadingIcon(),
          ],
        ),
      ),
    );
  }
}

// ── Anchor marker overlay ─────────────────────────────────────

class _AnchorMarkerOverlay extends StatelessWidget {
  final String label;
  final Color color;
  final int index;
  final bool isDragging;
  final bool isActive;

  const _AnchorMarkerOverlay({
    required this.label,
    required this.color,
    required this.index,
    this.isDragging = false,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final highlight = isDragging || isActive;
    final size = highlight ? 36.0 : 30.0;

    return Transform.translate(
      offset: Offset(0, -size / 2),
      child: FractionalTranslation(
        translation: const Offset(-0.5, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(
                  color: highlight ? Colors.white : Colors.white70,
                  width: highlight ? 2.5 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: highlight ? 0.85 : 0.55),
                    blurRadius: highlight ? 16 : 8,
                    spreadRadius: highlight ? 3 : 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '$index',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: highlight ? 15 : 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: highlight ? 1.0 : 0.85),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansTC',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Saved anchors on the live preview ─────────────────────────

/// The saved anchor quad drawn over the live preview, in the same box as the anchor editor, so a
/// camera that was knocked shows its anchors off the marks on the ground.
class SavedAnchorOverlay extends StatelessWidget {
  const SavedAnchorOverlay({super.key, required this.points});

  /// Normalised (0–1) points 1–6.
  final List<Offset> points;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SavedAnchorPainter(points),
    size: Size.infinite,
  );
}

class _SavedAnchorPainter extends CustomPainter {
  const _SavedAnchorPainter(this.points);

  final List<Offset> points;

  // (from, to, colour) as in the anchor editor: left 4-1, right 2-3, top 1-5-2, bottom 3-6-4,
  // middle 5-6
  static const _edges = [
    (3, 0, 3),
    (1, 2, 1),
    (0, 4, 0),
    (4, 1, 0),
    (2, 5, 2),
    (5, 3, 2),
    (4, 5, 4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length != 6) return;
    final pts = [for (final p in points) Offset(p.dx * size.width, p.dy * size.height)];
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke;
    final line = Paint()
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    for (final (a, b, colour) in _edges) {
      canvas.drawLine(pts[a], pts[b], shadow);
      canvas.drawLine(pts[a], pts[b], line..color = _kAnchorColors[colour]);
    }
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(pts[i], 6, Paint()..color = Colors.white);
      canvas.drawCircle(pts[i], 4.5, Paint()..color = _kAnchorColors[i]);
      final text = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(blurRadius: 3, color: Colors.black)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, pts[i] + const Offset(7, -16));
    }
  }

  @override
  bool shouldRepaint(_SavedAnchorPainter old) => old.points != points;
}

// ── Quad painter for live overlay ────────────────────────────

class _AnchorQuadPainter extends CustomPainter {
  final List<Offset> points;
  final double width;
  final double height;
  final int? draggingIdx;

  const _AnchorQuadPainter({
    required this.points,
    required this.width,
    required this.height,
    this.draggingIdx,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final pts = points.map((p) => Offset(p.dx * width, p.dy * height)).toList();

    final paint = Paint()
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    if (pts.length == 6) {
      final drawLine = (int pA, int pB, Color color) {
        final isDragEdge = draggingIdx != null && (draggingIdx == pA || draggingIdx == pB);
        paint
          ..color = color.withValues(alpha: isDragEdge ? 1.0 : 0.8)
          ..strokeWidth = isDragEdge ? 2.8 : 2.2;
        canvas.drawLine(pts[pA], pts[pB], paint);
      };

      // Left boundary (BL - TL)
      drawLine(3, 0, _kAnchorColors[3]);
      // Right boundary (TR - BR)
      drawLine(1, 2, _kAnchorColors[1]);
      // Top boundary segment 1 (TL - TM)
      drawLine(0, 4, _kAnchorColors[0]);
      // Top boundary segment 2 (TM - TR)
      drawLine(4, 1, _kAnchorColors[0]);
      // Bottom boundary segment 1 (BR - BM)
      drawLine(2, 5, _kAnchorColors[2]);
      // Bottom boundary segment 2 (BM - BL)
      drawLine(5, 3, _kAnchorColors[2]);
      // Middle line (TM - BM)
      drawLine(4, 5, _kAnchorColors[4]);

      // Semi-transparent fill of the entire quad area
      final path = Path()..addPolygon([pts[0], pts[1], pts[2], pts[3]], true);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF2979FF).withValues(alpha: 0.10)
          ..style = PaintingStyle.fill,
      );
    } else {
      // Legacy / intermediate drawing (less than 6 points)
      for (int i = 0; i < pts.length - 1; i++) {
        final isDragEdge = draggingIdx != null && (i == draggingIdx || i + 1 == draggingIdx);
        paint
          ..color = _kAnchorColors[i].withValues(alpha: isDragEdge ? 1.0 : 0.8)
          ..strokeWidth = isDragEdge ? 2.8 : 2.2;
        canvas.drawLine(pts[i], pts[i + 1], paint);
      }

      if (pts.length == 4) {
        final isDragEdge = draggingIdx != null && (draggingIdx == 3 || draggingIdx == 0);
        paint
          ..color = _kAnchorColors[3].withValues(alpha: isDragEdge ? 1.0 : 0.8)
          ..strokeWidth = isDragEdge ? 2.8 : 2.2;
        canvas.drawLine(pts[3], pts[0], paint);

        final path = Path()..addPolygon(pts, true);
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF2979FF).withValues(alpha: 0.12)
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_AnchorQuadPainter old) =>
      old.points != points ||
      old.width != width ||
      old.height != height ||
      old.draggingIdx != draggingIdx;
}

// ── Live magnifier painter ────────────────────────────────────
// Since we cannot clone the CameraPreview texture, we draw the anchor
// positions at zoom scale inside the magnifier circle so the user can
// at least see where the crosshair lands relative to the other points.

class _LiveMagnifierPainter extends CustomPainter {
  final Offset normPos;
  final double imgW;
  final double imgH;
  final double zoom;
  final double tx;
  final double ty;
  final List<Offset> points;
  final int draggingIdx;
  final Color color;

  const _LiveMagnifierPainter({
    required this.normPos,
    required this.imgW,
    required this.imgH,
    required this.zoom,
    required this.tx,
    required this.ty,
    required this.points,
    required this.draggingIdx,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Draw other anchor point dots at zoomed positions
    for (int i = 0; i < points.length; i++) {
      if (i == draggingIdx) continue;
      final px = points[i].dx * imgW * zoom + tx;
      final py = points[i].dy * imgH * zoom + ty;
      canvas.drawCircle(
        Offset(px, py),
        5,
        Paint()..color = _kAnchorColors[i].withValues(alpha: 0.8),
      );
    }

    // Crosshair lines (gap + line)
    const gap = 6.0;
    const lineLen = 16.0;
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(cx - gap - lineLen, cy), Offset(cx - gap, cy), linePaint);
    canvas.drawLine(Offset(cx + gap, cy), Offset(cx + gap + lineLen, cy), linePaint);
    canvas.drawLine(Offset(cx, cy - gap - lineLen), Offset(cx, cy - gap), linePaint);
    canvas.drawLine(Offset(cx, cy + gap), Offset(cx, cy + gap + lineLen), linePaint);

    // Center dot
    canvas.drawCircle(Offset(cx, cy), 4, Paint()..color = color);
    canvas.drawCircle(
      Offset(cx, cy),
      4,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_LiveMagnifierPainter old) => true;
}

// ── Pulsing badge ─────────────────────────────────────────────
// Owns its own AnimationController so parent doesn't rebuild on every tick.

class _PulsingBadge extends StatefulWidget {
  final Color color;
  final String label;

  const _PulsingBadge({required this.color, required this.label});

  @override
  State<_PulsingBadge> createState() => _PulsingBadgeState();
}

class _PulsingBadgeState extends State<_PulsingBadge> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(
      begin: 0.85,
      end: 1.15,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Transform.scale(
        scale: _anim.value,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Text(
            widget.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansTC',
            ),
          ),
        ),
      ),
    );
  }
}
