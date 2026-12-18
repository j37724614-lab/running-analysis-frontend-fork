import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/anchor/anchor_editor.dart';
import 'package:frontend/feature/anchor/anchor_widgets.dart';
import 'package:frontend/feature/record/camera_page/camera_loading_shimmer.dart';
import 'package:frontend/feature/record/camera_page/camera_preview_stack.dart';
import 'package:frontend/feature/record/camera_page/camera_role_badge.dart';
import 'package:frontend/feature/record/camera_page/record_camera.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_check.dart';
import 'package:frontend/feature/record/widget/anchor_distance_dialog.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/utils/touch_layout.dart';

/// The camera over the whole screen, where the anchors are marked on a still picture and the host
/// starts and stops the take.
class FullScreenCameraPage extends ConsumerStatefulWidget {
  const FullScreenCameraPage({super.key, required this.camera});

  final RecordCamera camera;

  @override
  ConsumerState<FullScreenCameraPage> createState() => _FullScreenCameraPageState();
}

class _FullScreenCameraPageState extends ConsumerState<FullScreenCameraPage> {
  // ── Camera state listener ───────────────────────────────────
  void _handleStateChange() {
    if (mounted) setState(() {});
  }

  // ── Anchor mode ─────────────────────────────────────────────
  static const _look = AnchorLook.camera;
  final _editor = AnchorEditor(grabRadius: 12);
  bool _anchorMode = false;
  AnchorResult? _savedAnchors; // what the editor started from

  // Snapshot taken when entering anchor mode (for magnifier)
  Uint8List? _snapshotBytes;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    widget.camera.changes.addListener(_handleStateChange);

    _loadAnchors(ref.read(recordControllerProvider).anchorResult);
  }

  @override
  void dispose() {
    widget.camera.changes.removeListener(_handleStateChange);
    _resumePreview();
    super.dispose();
  }

  void _resumePreview() {
    final controller = widget.camera.controller;
    if (controller != null && controller.value.isInitialized) {
      try {
        controller.resumePreview();
      } catch (e) {
        if (kDebugMode) print('無法恢復相機預覽: $e');
      }
    }
  }

  // ── Anchor helpers ──────────────────────────────────────────
  void _loadAnchors(AnchorResult? anchors) {
    _savedAnchors = anchors;
    _editor.load([for (final p in anchors?.points ?? const <AnchorPoint>[]) Offset(p.x, p.y)]);
  }

  Future<void> _confirmAnchor() async {
    final state = ref.read(recordControllerProvider);
    final distances = await showAnchorDistanceDialog(
      context: context,
      previous: _savedAnchors,
      asksBoardOffset: isTakeoffBoardCamera(state),
      role: cameraRoleInRoom(state, state.myCameraIndex),
    );
    if (distances == null || !mounted) return;
    final result = AnchorResult(
      points: [for (final p in _editor.points) AnchorPoint(p.dx, p.dy)],
      leftToMidDistanceM: distances.leftToMid,
      midToRightDistanceM: distances.midToRight,
      runwayWidthM: distances.runwayWidth,
      boardOffsetM: distances.boardOffset,
    );
    _savedAnchors = result;
    ref.read(recordControllerProvider.notifier).setAnchor(result);
    // Look for candidates in the actual video framing after the preview has resumed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.camera.checkBoard());
    });
    setState(() => _anchorMode = false);
    _resumePreview();
  }

  void _enterAnchorMode() async {
    if (_isCapturing) return;

    // Pre-load current anchor if any
    final existing = ref.read(recordControllerProvider).anchorResult;

    setState(() => _isCapturing = true);

    try {
      // 1. Take a snapshot of the current view for the magnifier
      final xFile = await widget.camera.controller?.takePicture();
      final bytes = await xFile?.readAsBytes();

      if (mounted) {
        setState(() {
          _loadAnchors(existing);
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
      final xFile = await widget.camera.controller?.takePicture();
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
              child: widget.camera.isPreviewAvailable
                  ? CameraPreviewStack(
                      camera: widget.camera,
                      isFullscreen: true,
                      anchorOverlay: _anchorMode ? _buildAnchorOverlay() : null,
                      snapshotBytes: _snapshotBytes,
                    )
                  : const CameraLoadingShimmer(),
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
                child: TakeoffBoardBadge(previewKey: widget.camera.fullscreenPreviewKey),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAnchorToggleButton() {
    final l10n = context.l10n;
    final isSet = ref.watch(recordControllerProvider.select((s) => s.anchorIsSet));
    // moved after the anchors were set: they may no longer fit
    final moved =
        isSet && ref.watch(recordControllerProvider.select((s) => s.anchorMovedDegrees != null));
    final setColor = moved ? Colors.orange.shade800 : const Color(0xFF00BFA5);
    return Positioned(
      top: 16,
      left: 16,
      child: SafeArea(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _enterAnchorMode,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSet ? setColor.withValues(alpha: 0.85) : Colors.black54,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: isSet ? setColor : Colors.white24, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      moved
                          ? Icons.warning_amber_rounded
                          : isSet
                          ? Icons.my_location
                          : Icons.location_off_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      moved ? '被移動過，請確認錨點' : (isSet ? l10n.anchorSet : l10n.setAnchor),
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
            const SizedBox(width: 8),
            // 跳遠：這台拍助跑道還是沙坑・踏板
            const CameraRoleBadge(),
          ],
        ),
      ),
    );
  }

  Widget _buildAnchorOverlay() {
    final labels = anchorLabels(context);
    final isTouch = isTouchLayout(context);
    final dragged = _editor.dragged;
    final state = ref.watch(recordControllerProvider);
    final role = cameraRoleInRoom(state, state.myCameraIndex);
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (_, constraints) {
          _editor.pictureSize = constraints.biggest;

          return GestureDetector(
            onTapDown: (d) => _editor.tapDown(d.localPosition),
            onTap: () => setState(() => _editor.tap(isTouch: isTouch)),
            onPanStart: (d) => setState(() => _editor.dragStart(d.localPosition, isTouch: isTouch)),
            onPanUpdate: (d) => setState(() => _editor.dragUpdate(d.localPosition)),
            onPanEnd: (_) => setState(_editor.dragEnd),
            child: Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: Stack(
                children: [
                  ...buildAnchorPoints(
                    context,
                    points: _editor.points,
                    pictureSize: _editor.pictureSize,
                    dragged: dragged,
                    selected: isTouch ? _editor.selected : null,
                    look: _look,
                  ),

                  if (!_editor.isComplete && dragged == null)
                    Positioned(
                      top: 20,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: AnchorNextBadge(
                          text: labels[_editor.points.length],
                          color: anchorColors[_editor.points.length],
                          look: _look,
                        ),
                      ),
                    ),

                  // 跳遠：這台要框什麼
                  if (role != null)
                    Positioned(
                      top: 68,
                      left: 80,
                      right: 80,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: dragged != null ? 0.08 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: Center(child: CameraRoleHint(role: role)),
                        ),
                      ),
                    ),

                  // ── Re-capture snapshot button (top right) ────────
                  Positioned(
                    top: 16,
                    right: 16,
                    child: IgnorePointer(
                      ignoring: dragged != null,
                      child: AnimatedOpacity(
                        opacity: dragged != null ? 0.08 : 1.0,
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
                  if (dragged != null)
                    AnchorMagnifier(
                      points: _editor.points,
                      dragged: dragged,
                      pictureSize: _editor.pictureSize,
                      look: _look,
                      picture: _snapshotBytes == null
                          ? null
                          : Image.memory(
                              _snapshotBytes!,
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.high,
                            ),
                      showsOtherPoints: true,
                    ),

                  // ── Action bar & Anchor point buttons (bottom) ────────────────────
                  Positioned(
                    bottom: 16,
                    left: 12,
                    right: 12,
                    child: IgnorePointer(
                      ignoring: dragged != null,
                      child: AnimatedOpacity(
                        opacity: dragged != null ? 0.08 : 1.0,
                        duration: const Duration(milliseconds: 150),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isTouch) ...[_buildAnchorPointButtons(), const SizedBox(height: 8)],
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

  Widget _buildActionBar() {
    final l10n = context.l10n;
    final hasPoints = _editor.points.isNotEmpty;
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              _anchorMode = false;
              _editor.dragEnd();
            });
            _resumePreview();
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
        AnchorEditButton(
          icon: Icons.undo,
          label: l10n.undo,
          onPressed: hasPoints ? () => setState(_editor.undo) : null,
          look: _look,
        ),
        const SizedBox(width: 6),
        AnchorEditButton(
          icon: Icons.refresh,
          label: l10n.clear,
          onPressed: hasPoints ? () => setState(_editor.clear) : null,
          look: _look,
        ),
        const Spacer(),
        AnchorConfirmButton(onPressed: _editor.isComplete ? _confirmAnchor : null, look: _look),
      ],
    );
  }

  Widget _buildAnchorPointButton(int i) {
    final labels = anchorLabels(context);
    final isSet = i < _editor.points.length;
    final isActive = _editor.selected == i;
    final color = anchorColors[i];
    final isAvailable = i < 4 || _editor.isComplete;

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.35,
      child: InkWell(
        onTap: isAvailable ? () => setState(() => _editor.selected = i) : null,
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
