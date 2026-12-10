import 'package:flutter/foundation.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/playback/widget/video_player_controller.dart';
import 'package:frontend/utils/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PlaybackMode { sequential, single }

/// Owns 3 [VideoControllerManager]s (one per camera) and orchestrates either
/// looping back-to-back "sequential" playback (cam0 -> cam1 -> cam2 -> cam0)
/// or playing a single camera's segment in isolation.
class TrialVideoPlaybackController extends ChangeNotifier {
  final String runSessionId;
  final List<VideoControllerManager> managers;

  PlaybackMode mode = PlaybackMode.single;
  int activeIndex = 0;

  /// Per-camera playback end (long jump: the athlete starts getting up in the
  /// sand). Playback pauses there instead of showing the walk out of the pit.
  final Map<int, Duration> endLimits = {};

  /// Multi-camera long jump, sequential playback only: the runway camera hands over to the pit
  /// camera at the toe-off ([handoffEnds]: where the earlier camera stops, [handoffStarts]: where
  /// the next one starts), so the jump plays once on one real-time line.
  final Map<int, Duration> handoffEnds = {};
  final Map<int, Duration> handoffStarts = {};
  final Map<int, Duration> _lastPositions = {};
  final Map<int, Duration> _lastPlayingPosition = {};
  bool _disposed = false;
  Future<void> _stepChain = Future.value();

  TrialVideoPlaybackController({required this.runSessionId, required this.managers}) {
    for (var i = 0; i < managers.length; i++) {
      managers[i].controller.addListener(() => _onTick(i));
    }
  }

  bool get isDisposed => _disposed;

  bool _valid(int cameraIndex) => !_disposed && cameraIndex >= 0 && cameraIndex < managers.length;

  void setEndLimit(int cameraIndex, Duration end) {
    if (!_valid(cameraIndex)) return;
    endLimits[cameraIndex] = end;
    notifyListeners();
  }

  void setHandoff(int fromCamera, Duration fromEnd, int toCamera, Duration toStart) {
    if (!_valid(fromCamera) || !_valid(toCamera)) return;
    handoffEnds[fromCamera] = fromEnd;
    handoffStarts[toCamera] = toStart;
    notifyListeners();
  }

  bool get hasHandoff => handoffEnds.isNotEmpty;

  /// Multi-camera long jump: the review shows only this camera (the pit camera, which films the last
  /// steps, the take-off and the landing; the runway camera's measurements are drawn on it). The other
  /// cameras appear only after [toggleAllCameras].
  int? primaryCamera;
  bool showAllCameras = false;

  void setPrimaryCamera(int cameraIndex) {
    if (!_valid(cameraIndex) || primaryCamera == cameraIndex) return;
    primaryCamera = cameraIndex;
    activeIndex = cameraIndex;
    notifyListeners();
  }

  void toggleAllCameras() {
    if (_disposed) return;
    showAllCameras = !showAllCameras;
    if (!showAllCameras) {
      pauseAll();
      mode = PlaybackMode.single;
      if (primaryCamera != null) activeIndex = primaryCamera!;
    }
    notifyListeners();
  }

  /// The cameras the panel shows.
  List<int> get visibleCameras => primaryCamera != null && !showAllCameras
      ? [primaryCamera!]
      : List.generate(managers.length, (i) => i);

  // ── Playback speed and frame stepping (YouTube-style controls) ──

  /// The speeds offered in the menu, as on YouTube.
  static const List<double> speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  /// Review videos are exported at 59.94 fps.
  static const Duration frameDuration = Duration(microseconds: 16683);

  /// Current speed, shared by every camera so a multi-camera replay stays in step.
  double speed = 1.0;

  void setSpeed(double value) {
    if (_disposed) return;
    speed = value;
    for (final manager in managers) {
      manager.controller.setPlaybackSpeed(value);
    }
    notifyListeners();
  }

  /// Next / previous speed in [speeds] (Shift+> / Shift+< on YouTube).
  void stepSpeed(int direction) {
    final index = speeds.indexOf(speed);
    final next = (index < 0 ? speeds.indexOf(1.0) : index) + direction;
    if (next >= 0 && next < speeds.length) setSpeed(speeds[next]);
  }

  /// Pause and move one camera by [frames] frames (. and , on YouTube). Calls are queued, so holding
  /// the key steps frame by frame instead of reading a position that a previous step is still changing.
  Future<void> stepFrame(int cameraIndex, int frames) {
    _stepChain = _stepChain.then((_) => _stepFrameNow(cameraIndex, frames)).catchError((_) {});
    return _stepChain;
  }

  Future<void> _stepFrameNow(int cameraIndex, int frames) async {
    if (!_valid(cameraIndex)) return;
    mode = PlaybackMode.single;
    for (final manager in managers) {
      manager.pause();
    }
    activeIndex = cameraIndex;
    final controller = managers[cameraIndex].controller;
    // value.position is refreshed on a timer and can lag right after a pause; ask the player.
    final current = await controller.position ?? controller.value.position;
    if (!_valid(cameraIndex)) return;
    var target = current + frameDuration * frames;
    if (target < Duration.zero) target = Duration.zero;
    final end = effectiveEnd(cameraIndex);
    if (end != null && target > end) target = end;
    _lastPositions[cameraIndex] = target;
    await controller.seekTo(target);
    if (!_disposed) notifyListeners();
  }

  /// The end limit, unless the video file already ends there (the backend cuts long-jump review videos
  /// at the attempt end; only older, uncut videos still need the limit).
  Duration? limitFor(int index) {
    if (!_valid(index)) return null;
    final limit = endLimits[index];
    final duration = managers[index].controller.value.duration;
    if (limit == null || duration <= Duration.zero) return null;
    return duration - limit > const Duration(milliseconds: 150) ? limit : null;
  }

  /// Where playback of this camera ends: the attempt end on an uncut video, otherwise the video's end.
  Duration? effectiveEnd(int index) {
    if (!_valid(index)) return null;
    final duration = managers[index].controller.value.duration;
    return limitFor(index) ?? (duration > Duration.zero ? duration : null);
  }

  /// Whether this camera sits at its end (so play means replay).
  bool atEnd(int index) {
    if (!_valid(index)) return false;
    final value = managers[index].controller.value;
    final limit = limitFor(index);
    if (limit != null && value.position >= limit - const Duration(milliseconds: 50)) return true;
    return value.isCompleted ||
        (value.duration > Duration.zero && value.position >= value.duration - const Duration(milliseconds: 50));
  }

  static Future<TrialVideoPlaybackController> create(String runSessionId, int cameraCount, {Ref? ref}) async {
    // Same auth-token appending as video_player_controller.dart's videoManagerProvider -- this URL is
    // handed straight to VideoPlayerController.networkUrl, bypassing NetUtils/Dio. Read once, up front.
    final token = ref?.read(authProvider).token;
    final managers = <VideoControllerManager>[];
    try {
      for (var i = 0; i < cameraCount; i++) {
        var url = API.getRunSessionCameraVideo(runSessionId, i);
        if (token != null && token.isNotEmpty) {
          final separator = url.contains('?') ? '&' : '?';
          url = '$url${separator}token=$token';
        }
        final manager = VideoControllerManager(url);
        managers.add(manager);
        await manager.initializeAll();
      }
    } catch (_) {
      for (final manager in managers) {
        manager.dispose();
      }
      rethrow;
    }
    return TrialVideoPlaybackController(runSessionId: runSessionId, managers: managers);
  }

  void _onTick(int index) {
    if (_disposed) return;
    final value = managers[index].controller.value;
    final limit = limitFor(index);
    final previous = _lastPositions[index] ?? Duration.zero;
    _lastPositions[index] = value.position;
    if (value.isPlaying) _lastPlayingPosition[index] = value.position;
    // Only when playback crosses the limit (see toggleSingle: a replay waits for its seek to 0 first).
    if (limit != null && value.isPlaying && previous < limit && value.position >= limit) {
      // Stop at the attempt end; in sequential mode this also advances.
      managers[index].pause();
      managers[index].seek(limit);
      if (mode == PlaybackMode.sequential && index == activeIndex) _advanceSequential();
      return;
    }
    if (mode != PlaybackMode.sequential || index != activeIndex) return;
    final handoff = handoffEnds[index];
    if (handoff != null && value.isPlaying && previous < handoff && value.position >= handoff) {
      _advanceSequential();
      return;
    }
    // Advance only when playback itself ran to the end -- not when a paused video is scrubbed there
    // (the player also marks a seek to the very end as "completed").
    final end = value.duration - const Duration(milliseconds: 50);
    final ranToEnd =
        (_lastPlayingPosition[index] ?? Duration.zero) >= value.duration - const Duration(milliseconds: 400);
    if (!value.isPlaying && value.duration > Duration.zero && value.position >= end && ranToEnd) {
      _lastPlayingPosition[index] = Duration.zero;
      _advanceSequential();
    }
  }

  void _advanceSequential() {
    managers[activeIndex].pause();
    if (activeIndex + 1 >= managers.length) {
      // Keep the replay workspace running continuously: after CAM3, restart
      // CAM1 rather than leaving the final camera parked at its last frame.
      activeIndex = 0;
    } else {
      activeIndex += 1;
    }
    _replay(activeIndex, from: handoffStarts[activeIndex] ?? Duration.zero);
    notifyListeners();
  }

  /// Seek to the start (or [from]), then play -- in that order, so the stale end position cannot stop
  /// the replay.
  Future<void> _replay(int index, {Duration from = Duration.zero}) async {
    final manager = managers[index];
    await manager.controller.seekTo(from);
    if (_disposed) return;
    _lastPositions[index] = from;
    _lastPlayingPosition[index] = from;
    manager.play();
  }

  void playSequential() {
    if (_disposed) return;
    mode = PlaybackMode.sequential;
    for (final manager in managers) {
      manager.pause();
    }
    activeIndex = 0;
    _replay(0);
    notifyListeners();
  }

  void playSingle(int cameraIndex) {
    if (!_valid(cameraIndex)) return;
    mode = PlaybackMode.single;
    for (var i = 0; i < managers.length; i++) {
      if (i == cameraIndex) continue;
      managers[i].pause();
    }
    activeIndex = cameraIndex;
    managers[cameraIndex].play();
    notifyListeners();
  }

  void toggleSingle(int cameraIndex) {
    if (!_valid(cameraIndex)) return;
    final manager = managers[cameraIndex];
    final wasPlaying = manager.controller.value.isPlaying;

    // An explicit per-camera action leaves sequential mode so pausing a
    // segment cannot automatically advance to the next camera.
    mode = PlaybackMode.single;
    for (var i = 0; i < managers.length; i++) {
      if (i != cameraIndex) managers[i].pause();
    }
    activeIndex = cameraIndex;

    if (wasPlaying) {
      _pauseAndSync(manager);
    } else if (atEnd(cameraIndex)) {
      _replay(cameraIndex);
    } else {
      manager.play();
    }
    notifyListeners();
  }

  /// Show one moment of one camera (e.g. the take-off frame): pause everything, seek there.
  void seekTo(int cameraIndex, Duration position) {
    if (!_valid(cameraIndex)) return;
    mode = PlaybackMode.single;
    for (final manager in managers) {
      manager.pause();
    }
    activeIndex = cameraIndex;
    _lastPositions[cameraIndex] = position;
    managers[cameraIndex].seek(position);
    notifyListeners();
  }

  /// Short on-video feedback for keyboard actions (YouTube-style), e.g. "下一幀" or "0.5x".
  String? hint;
  int hintSerial = 0;

  void showHint(String text) {
    if (_disposed) return;
    hint = text;
    hintSerial++;
    notifyListeners();
  }

  /// Seek by [delta] (J / L), keeping play/pause; clamped to the clip and the attempt end.
  Future<void> seekBy(int cameraIndex, Duration delta) async {
    if (!_valid(cameraIndex)) return;
    mode = PlaybackMode.single;
    activeIndex = cameraIndex;
    final controller = managers[cameraIndex].controller;
    final current = await controller.position ?? controller.value.position;
    if (!_valid(cameraIndex)) return;
    scrubTo(cameraIndex, current + delta < Duration.zero ? Duration.zero : current + delta);
  }

  /// Jump to a fraction of the clip (0-9 keys = 0 %..90 %, End = 1.0), keeping play/pause.
  void seekToFraction(int cameraIndex, double fraction) {
    final end = effectiveEnd(cameraIndex);
    if (end == null) return;
    scrubTo(cameraIndex, end * fraction.clamp(0.0, 1.0));
  }

  /// Slider scrubbing: seek without changing play/pause, never past the attempt end.
  void scrubTo(int cameraIndex, Duration position) {
    if (!_valid(cameraIndex)) return;
    mode = PlaybackMode.single;
    final end = effectiveEnd(cameraIndex);
    final target = end != null && position > end ? end : position;
    _lastPositions[cameraIndex] = target;
    managers[cameraIndex].seek(target);
    notifyListeners();
  }

  void pauseAll() {
    if (_disposed) return;
    mode = PlaybackMode.single;
    for (final manager in managers) {
      _pauseAndSync(manager);
    }
    notifyListeners();
  }

  /// Pause and refresh the shown position: the player only updates it on a timer while playing, so the
  /// time label and slider would otherwise stay a fraction of a second behind the frame on screen.
  Future<void> _pauseAndSync(VideoControllerManager manager) async {
    final wasPlaying = manager.controller.value.isPlaying;
    manager.pause();
    if (!wasPlaying) return;
    final position = await manager.controller.position;
    // Skip if the user already pressed play again (the seek would jump playback back).
    if (_disposed || position == null || manager.controller.value.isPlaying) return;
    manager.seek(position);
  }

  @override
  void dispose() {
    _disposed = true;
    for (final manager in managers) {
      manager.dispose();
    }
    super.dispose();
  }
}
