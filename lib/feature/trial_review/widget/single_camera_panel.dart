import 'package:flutter/services.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:flutter/gestures.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:frontend/feature/playback/widget/video_player_controller.dart';
import 'package:frontend/feature/trial_review/widget/video_shortcuts.dart';
import 'package:video_player/video_player.dart';

// Fraction of native video height to keep (the runway/runner band); rows
// outside this range are cropped out entirely, not just scaled down.
//
// Tuned against a 1280x720 test clip: bottom pixel 550 (contact points
// ~461-500, plus room for the "S{n} L=...m" label core/overlay.py draws
// below each point -- label_y = contact_y + 43 or +70, see
// ankle_step_stride.py/overlay.py -- whose deepest point lands at ~543).
// Expressed as a *fraction* of native height (288/720 .. 550/720) and
// applied proportionally rather than as fixed pixels, so a differently
// framed/resolution source (e.g. a 1920x1080 clip, where those same rows
// sit at ~648-722px) keeps the same relative framing instead of having its
// landing points and labels fall entirely outside a fixed pixel band.
const double _kCropTopFraction = 288.0 / 720.0;
const double _kCropBottomFraction = 550.0 / 720.0;

class SingleCameraPanel extends StatefulWidget {
  final int cameraIndex;
  final VideoControllerManager manager;
  final bool isActive;
  final VoidCallback onTogglePlayback;
  // When stacking 2-3 cameras, each panel must stretch to fill its share of
  // the available height (that's the whole point of the flat crop ratio
  // above -- to waste as little of that fixed height budget as possible).
  // With only one camera there's no sibling competing for that height, so
  // stretching just paints a lot of extra black background around a
  // comparatively short, wide video. Set this false to size the panel to
  // the video's own aspect ratio instead and stop at that -- see
  // TripleVideoPanel for which case picks which.
  final bool fillAvailableHeight;

  /// Show the whole frame instead of the runway band. A single camera (the long-jump pit camera) has
  /// room for it, and the band would cut off the athlete at the top of the flight.
  final bool fullFrame;

  /// Shared playback speed and its setter, and frame stepping (YouTube-style control bar).
  final double speed;
  final ValueChanged<double>? onSpeedChanged;
  final ValueChanged<int>? onStepFrame;

  /// Attempt end on an uncut video (null when the file itself ends there): playback, the replay icon and
  /// the slider all stop at it.
  final Duration? endLimit;

  /// Slider seeks go through the playback controller (single mode, clamped to the end).
  final ValueChanged<Duration>? onScrub;

  /// Keyboard feedback shown briefly on the picture (YouTube-style); a new [hintSerial] shows it again.
  final String? hint;
  final int hintSerial;

  /// Badge text instead of "Cam n" (the speed is still added).
  final String? label;

  /// False: no control bar -- a camera that follows another one is driven from that one's bar.
  final bool showControls;

  /// The camera a click plays / pauses, when not this one (a camera following another one): the
  /// flashed play / pause icon follows that camera.
  final VideoControllerManager? clickPlays;

  /// Drawn over the video, laid out in the video's native pixels (zooms and crops with it).
  final Widget? videoOverlay;

  const SingleCameraPanel({
    super.key,
    required this.cameraIndex,
    required this.manager,
    required this.isActive,
    required this.onTogglePlayback,
    this.fillAvailableHeight = true,
    this.fullFrame = false,
    this.speed = 1.0,
    this.onSpeedChanged,
    this.onStepFrame,
    this.endLimit,
    this.onScrub,
    this.hint,
    this.hintSerial = 0,
    this.label,
    this.showControls = true,
    this.clickPlays,
    this.videoOverlay,
  });

  @override
  State<SingleCameraPanel> createState() => _SingleCameraPanelState();
}

class _SingleCameraPanelState extends State<SingleCameraPanel> {
  // Owns the pinch/scroll-to-zoom transform for this camera's magnifier
  // (item 2 of the professor's feedback -- see
  // docs/developer/trial_review_advanced_features_plan.md). A literal
  // floating loupe that duplicates the live video isn't practical: the
  // video is a browser <video> platform view, not a plain Flutter image, so
  // it can't be captured/redrawn a second time at a different scale the way
  // anchor_point_dialog.dart's static-frame magnifier does. InteractiveViewer
  // instead zooms/pans the video in place, which Flutter Web's platform-view
  // compositor does support (it's just an ancestor transform).
  final TransformationController _zoomController = TransformationController();

  String? _hintText;
  int _hintToken = 0;

  @override
  void didUpdateWidget(covariant SingleCameraPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hint != null && widget.hintSerial != oldWidget.hintSerial) {
      final token = ++_hintToken;
      _hintText = widget.hint;
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted && token == _hintToken) setState(() => _hintText = null);
      });
    }
  }

  /// Icon flashed in the centre after a click on the picture (null = hidden).
  IconData? _flash;
  int _flashToken = 0;

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (resolved) {
      final scroll = resolved as PointerScrollEvent;
      final keyboard = HardwareKeyboard.instance;
      if (keyboard.isControlPressed || keyboard.isMetaPressed) {
        _zoomAt(scroll.localPosition, scroll.scrollDelta.dy);
      } else {
        Scrollable.maybeOf(context)?.position.pointerScroll(scroll.scrollDelta.dy);
      }
    });
  }

  /// Zoom by a wheel step around [focal] (in the zoomed child's coordinates), within 1x..4x.
  void _zoomAt(Offset focal, double scrollDy) {
    final current = _zoomController.value;
    final currentScale = current.getMaxScaleOnAxis();
    final target = (currentScale * math.exp(-scrollDy / 200)).clamp(1.0, 4.0);
    if (target <= 1.0001) {
      _resetZoom();
      return;
    }
    final factor = target / currentScale;
    final step = Matrix4.identity()
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(factor, factor, 1, 1)
      ..translateByDouble(-focal.dx, -focal.dy, 0, 1);
    setState(() => _zoomController.value = current.clone()..multiply(step));
  }

  void _togglePlayback() {
    final willPlay = !(widget.clickPlays ?? manager).isPlaying;
    widget.onTogglePlayback();
    final token = ++_flashToken;
    setState(() => _flash = willPlay ? Icons.play_arrow : Icons.pause);
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted && token == _flashToken) setState(() => _flash = null);
    });
  }

  @override
  void dispose() {
    _zoomController.dispose();
    super.dispose();
  }

  void _resetZoom() {
    setState(() => _zoomController.value = Matrix4.identity());
  }

  int get cameraIndex => widget.cameraIndex;
  VideoControllerManager get manager => widget.manager;
  bool get isActive => widget.isActive;
  VoidCallback get onTogglePlayback => widget.onTogglePlayback;
  bool get fillAvailableHeight => widget.fillAvailableHeight;

  @override
  Widget build(BuildContext context) {
    final nativeWidth = manager.controller.value.size.width;
    final nativeHeight = manager.controller.value.size.height;
    final cropTop = nativeHeight > 0 && !widget.fullFrame ? nativeHeight * _kCropTopFraction : 0.0;
    final cropBottom = nativeHeight > 0
        ? (widget.fullFrame ? nativeHeight : nativeHeight * _kCropBottomFraction)
        : 0.0;
    final cropHeight = cropBottom - cropTop;
    final name = widget.label ?? 'Cam ${cameraIndex + 1}';
    final aspectRatio = nativeWidth <= 0 || cropHeight <= 0 ? 16 / 9 : nativeWidth / cropHeight;

    final videoBox = ColoredBox(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Proportional-band crop: keep only source rows [cropTop,
          // cropBottom) -- the runway/runner band -- at full native width,
          // discarding the sky/background above and below it. That cropped
          // rectangle (native width x cropHeight) is then uniformly scaled
          // (never distorted, since the AspectRatio box below shares its
          // exact ratio) to fill the slot. Being much flatter than the full
          // 16:9 frame, it fits a short stacked slot with far less
          // black-bar waste than showing the whole frame.
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _zoomController,
              minScale: 1.0,
              maxScale: 4.0,
              // Mouse wheel scrolls the page; Ctrl/⌘ + wheel zooms (pinch zoom is untouched). Registered
              // inside the InteractiveViewer so it wins the wheel event before the viewer's own zoom.
              child: Listener(
                onPointerSignal: _onPointerSignal,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: AspectRatio(
                        aspectRatio: aspectRatio,
                        child: FittedBox(
                          fit: BoxFit.fill,
                          child: SizedBox(
                            width: nativeWidth,
                            height: cropHeight,
                            child: ClipRect(
                              child: Transform.translate(
                                offset: Offset(0, -cropTop),
                                // OverflowBox forces the video to lay out at its
                                // true native size -- a plain SizedBox here
                                // would get clamped to the tight (native width x
                                // cropHeight) constraint from above before the
                                // translate/clip ever ran, which is what
                                // produced a blank frame.
                                child: OverflowBox(
                                  alignment: Alignment.topLeft,
                                  minWidth: nativeWidth,
                                  maxWidth: nativeWidth,
                                  minHeight: nativeHeight,
                                  maxHeight: nativeHeight,
                                  child: widget.videoOverlay == null
                                      ? VideoPlayer(manager.controller)
                                      : Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            VideoPlayer(manager.controller),
                                            widget.videoOverlay!,
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // The browser's <video> element would swallow clicks; this transparent Flutter layer
                    // on top takes them: click anywhere = play / pause (as on YouTube). No double-click
                    // action, so a single click reacts at once (reset the zoom with the corner button).
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _togglePlayback,
                        child: const ColoredBox(color: Color(0x00000000)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Keyboard feedback ("下一幀 ▶", "0.5x", …) at the top centre.
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: _hintText == null ? 0.0 : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xB3000000),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _hintText ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Brief play/pause flash in the centre after a click on the picture.
          IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              opacity: _flash == null ? 0.0 : 1.0,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(color: Color(0x73000000), shape: BoxShape.circle),
                child: Icon(_flash ?? Icons.play_arrow, size: 34, color: Colors.white),
              ),
            ),
          ),
          Positioned(
            // bottom-left: the overlay video already prints time/steps in its top-left corner
            bottom: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.speed == 1.0 ? name : '$name · ${_speedLabel(context, widget.speed)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          // Centre play / replay button (a real button, not just an indicator).
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: manager.controller,
            builder: (context, value, _) {
              final ended = _atClipEnd(value, widget.endLimit);
              return IgnorePointer(
                ignoring: value.isPlaying,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: value.isPlaying ? 0.0 : 1.0,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _togglePlayback,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(
                          ended ? Icons.replay : Icons.play_arrow,
                          size: 36,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          // Only shown once zoomed in, so it doesn't compete with the
          // play/pause button when the view is at rest.
          Positioned(
            bottom: 6,
            right: 6,
            child: ValueListenableBuilder<Matrix4>(
              valueListenable: _zoomController,
              builder: (context, matrix, _) {
                if (matrix.isIdentity()) return const SizedBox.shrink();
                return IconButton.filledTonal(
                  iconSize: 18,
                  tooltip: context.l10n.reviewResetCameraZoom((cameraIndex + 1).toString()),
                  onPressed: _resetZoom,
                  icon: const Icon(Icons.zoom_out_map),
                );
              },
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? Theme.of(context).primaryColor : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: fillAvailableHeight ? MainAxisSize.max : MainAxisSize.min,
        children: [
          // Stacking 2-3 cameras: stretch to fill the fixed height budget
          // (the whole point of the flat crop ratio is to not waste it).
          // A single camera has no sibling competing for that height, so
          // instead of stretching a lot of extra black background, size the
          // panel to the video's own aspect ratio and stop there.
          fillAvailableHeight
              ? Expanded(child: videoBox)
              : AspectRatio(aspectRatio: aspectRatio, child: videoBox),
          if (widget.showControls)
            _VideoControlBar(
              manager: manager,
              endLimit: widget.endLimit,
              onScrub: widget.onScrub,
              onTogglePlayback: onTogglePlayback,
              speed: widget.speed,
              onSpeedChanged: widget.onSpeedChanged,
              onStepFrame: widget.onStepFrame,
            ),
        ],
      ),
    );
  }
}

/// At the end of the clip (or of the attempt on an uncut video), so the play button means replay.
bool _atClipEnd(VideoPlayerValue value, Duration? endLimit) {
  if (endLimit != null && value.position >= endLimit - const Duration(milliseconds: 50)) {
    return true;
  }
  return value.isCompleted ||
      (value.duration > Duration.zero &&
          value.position >= value.duration - const Duration(milliseconds: 50));
}

String _speedLabel(BuildContext context, double speed) => speed == 1.0
    ? context.l10n.reviewNormalSpeedShort
    : '${speed.toString().replaceAll(RegExp(r'\.0$'), '')}x';

/// YouTube-style control bar: play/pause, frame step, time, seek slider and the playback-speed menu.
class _VideoControlBar extends StatefulWidget {
  const _VideoControlBar({
    required this.manager,
    this.endLimit,
    this.onScrub,
    required this.onTogglePlayback,
    required this.speed,
    this.onSpeedChanged,
    this.onStepFrame,
  });

  final VideoControllerManager manager;
  final Duration? endLimit;
  final ValueChanged<Duration>? onScrub;
  final VoidCallback onTogglePlayback;
  final double speed;
  final ValueChanged<double>? onSpeedChanged;
  final ValueChanged<int>? onStepFrame;

  @override
  State<_VideoControlBar> createState() => _VideoControlBarState();
}

class _VideoControlBarState extends State<_VideoControlBar> {
  static const _bar = Color(0xFF0F172A);
  static const _speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
  bool _isDragging = false;
  double _dragPosition = 0;

  String _seconds(double ms) => (ms / 1000).toStringAsFixed(2);

  Widget _icon(IconData icon, String tooltip, VoidCallback? onPressed) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      color: Colors.white,
      disabledColor: Colors.white24,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: widget.manager.controller,
      builder: (context, value, _) {
        // The bar spans the attempt only: an uncut video's walk-out after the end limit is not reachable.
        final end = widget.endLimit ?? value.duration;
        final duration = end.inMilliseconds.toDouble();
        final max = duration > 0 ? duration : 1.0;
        final playbackPosition = value.position.inMilliseconds.toDouble();
        final position = (_isDragging ? _dragPosition : playbackPosition).clamp(0.0, max);
        final ended = _atClipEnd(value, widget.endLimit);

        return Container(
          color: _bar,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          height: 40,
          child: Row(
            children: [
              _icon(
                value.isPlaying ? Icons.pause : (ended ? Icons.replay : Icons.play_arrow),
                value.isPlaying
                    ? context.l10n.reviewPause
                    : (ended ? context.l10n.reviewReplayShort : context.l10n.reviewPlay),
                widget.onTogglePlayback,
              ),
              _icon(
                Icons.skip_previous,
                context.l10n.reviewPreviousFrameShortcut,
                widget.onStepFrame == null ? null : () => widget.onStepFrame!(-1),
              ),
              _icon(
                Icons.skip_next,
                context.l10n.reviewNextFrameShortcut,
                widget.onStepFrame == null ? null : () => widget.onStepFrame!(1),
              ),
              const SizedBox(width: 4),
              Text(
                '${_seconds(position)} / ${_seconds(max)} s',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: const Color(0xFF60A5FA),
                    inactiveTrackColor: Colors.white24,
                    thumbColor: Colors.white,
                  ),
                  child: Slider(
                    min: 0,
                    max: max,
                    value: position,
                    onChangeStart: duration <= 0
                        ? null
                        : (position) => setState(() {
                            _isDragging = true;
                            _dragPosition = position;
                          }),
                    onChanged: duration <= 0
                        ? null
                        : (position) => setState(() => _dragPosition = position),
                    onChangeEnd: duration <= 0
                        ? null
                        : (position) {
                            final target = Duration(milliseconds: position.round());
                            if (widget.onScrub != null) {
                              widget.onScrub!(target);
                            } else {
                              widget.manager.controller.seekTo(target);
                            }
                            setState(() {
                              _isDragging = false;
                              _dragPosition = position;
                            });
                          },
                  ),
                ),
              ),
              _icon(
                Icons.keyboard_outlined,
                context.l10n.reviewShortcutsTooltip,
                () => showVideoShortcutsHelp(context),
              ),
              PopupMenuButton<double>(
                tooltip: context.l10n.reviewPlaybackSpeed,
                enabled: widget.onSpeedChanged != null,
                color: const Color(0xF0202124),
                // open upward over the picture, like YouTube's settings menu
                position: PopupMenuPosition.over,
                offset: const Offset(0, -336),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (speed) => widget.onSpeedChanged?.call(speed),
                itemBuilder: (context) => [
                  PopupMenuItem<double>(
                    enabled: false,
                    height: 36,
                    child: Text(
                      context.l10n.reviewPlaybackSpeed,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  for (final speed in _speeds)
                    PopupMenuItem<double>(
                      value: speed,
                      height: 36,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: speed == widget.speed
                                ? const Icon(Icons.check, size: 16, color: Colors.white)
                                : null,
                          ),
                          Text(
                            speed == 1.0
                                ? context.l10n.reviewNormalSpeedShort
                                : speed.toString().replaceAll(RegExp(r'\.0$'), ''),
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                ],
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.speed == 1.0 ? Colors.transparent : const Color(0xFF1D4ED8),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.speed, size: 16, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        widget.speed == 1.0 ? '1x' : _speedLabel(context, widget.speed),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
