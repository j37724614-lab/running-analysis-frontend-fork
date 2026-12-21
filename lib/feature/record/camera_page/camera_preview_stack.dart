import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/anchor/anchor_widgets.dart';
import 'package:frontend/feature/record/camera_page/camera_corner_buttons.dart';
import 'package:frontend/feature/record/camera_page/camera_loading_shimmer.dart';
import 'package:frontend/feature/record/camera_page/camera_role_badge.dart';
import 'package:frontend/feature/record/camera_page/camera_zoom_controls.dart';
import 'package:frontend/feature/record/camera_page/full_screen_record_button.dart';
import 'package:frontend/feature/record/camera_page/record_camera.dart';
import 'package:frontend/feature/record/camera_page/start_countdown_overlay.dart';
import 'package:frontend/feature/record/level/camera_level_overlay.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_check.dart';
import 'package:frontend/feature/record/widget/reconnecting_banner.dart';
import 'package:frontend/feature/record/widget/sitting_out_banner.dart';
import 'package:frontend/feature/record/widget/upload_queue_badge.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The camera preview with everything on top of it, for the room page and for full screen. While
/// the anchors are marked, [anchorOverlay] lies on the picture and the rest is hidden.
class CameraPreviewStack extends ConsumerWidget {
  const CameraPreviewStack({
    super.key,
    required this.camera,
    required this.isFullscreen,
    this.anchorOverlay,
    this.snapshotBytes,
  });

  final RecordCamera camera;
  final bool isFullscreen;
  final Widget? anchorOverlay;

  /// The still picture the anchors are marked on.
  final Uint8List? snapshotBytes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = camera.controller;
    if (controller == null || !controller.value.isInitialized) return const CameraLoadingShimmer();

    final state = ref.watch(recordControllerProvider);
    final isAnchorMode = anchorOverlay != null;
    final isUpright = MediaQuery.orientationOf(context) == Orientation.portrait;
    final borderRadius = isFullscreen ? BorderRadius.zero : BorderRadius.circular(16);
    final canZoom =
        camera.maxZoom > camera.minZoom &&
        state.status != RecordStatus.recording &&
        state.status != RecordStatus.uploading;

    final content = Stack(
      children: [
        _buildPicture(controller, state, isUpright: isUpright),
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
        if (!isAnchorMode && canZoom) ...[
          Positioned(left: 16, bottom: 24, top: 24, child: CameraZoomSlider(camera: camera)),
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(child: CameraZoomPresets(camera: camera)),
          ),
        ],
        if (!isAnchorMode && isFullscreen && state.role == RecordRole.master)
          const Positioned(bottom: 24, right: 24, child: FullScreenRecordButton()),
        // under the corner buttons: an upload stalled by the network must not trap the user in full
        // screen; over the record button, so that no take starts meanwhile
        if (camera.isUploading) Positioned.fill(child: _UploadingCover(borderRadius: borderRadius)),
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
                if (!kIsWeb) ...[const KeepInPhotosButton(), const SizedBox(width: 8)],
                const CameraLevelButton(),
                const SizedBox(width: 10),
                FullscreenButton(
                  isFullscreen: isFullscreen,
                  onTap: isFullscreen
                      ? () => Navigator.of(context, rootNavigator: true).pop()
                      : camera.enterFullscreen,
                ),
              ],
            ),
          ),
        if (isUpright)
          Positioned.fill(
            child: IgnorePointer(child: _TurnPhoneHint(borderRadius: borderRadius)),
          ),
        // 位置與右上角控制圖示（top: 16）保持一致對齊
        if (!isFullscreen) ...[
          Positioned(
            top: 16,
            left: 16,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: camera.enterFullscreen, // 引導進入全螢幕設定
                  child: _AnchorStatusBadge(isSet: state.anchorIsSet),
                ),
                const SizedBox(width: 8),
                // 跳遠：這台拍助跑道還是沙坑・踏板
                const CameraRoleBadge(),
              ],
            ),
          ),
          // 白色踏板：看不看得到（跳遠，點錨點前就有）；沙坑機設好錨點後改成選候選，在錨點 badge 下方
          Positioned(
            top: 64,
            left: 16,
            child: TakeoffBoardBadge(previewKey: camera.pagePreviewKey),
          ),
        ],
      ],
    );

    return isFullscreen ? content : ClipRRect(borderRadius: borderRadius, child: content);
  }

  /// The picture and what is drawn to fit it exactly, always landscape.
  Widget _buildPicture(CameraController controller, RecordState state, {required bool isUpright}) {
    final ratio = controller.value.aspectRatio;
    final isPictureUpright = ratio < 1;
    final quarterTurns = isUpright && isPictureUpright ? 3 : 0; // 逆時針轉 90 度
    final anchorOverlay = this.anchorOverlay;
    final snapshotBytes = this.snapshotBytes;
    final anchors = state.anchorResult;

    return AspectRatio(
      aspectRatio: isPictureUpright ? 1 / ratio : ratio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            key: isFullscreen ? camera.fullscreenPreviewKey : camera.pagePreviewKey,
            child: RotatedBox(quarterTurns: quarterTurns, child: CameraPreview(controller)),
          ),
          if (anchorOverlay != null) ...[
            if (snapshotBytes != null)
              Positioned.fill(
                child: RotatedBox(
                  quarterTurns: quarterTurns,
                  child: Image.memory(snapshotBytes, fit: BoxFit.cover),
                ),
              ),
            // 直接放在這裡，確保座標與影像 1:1 對應
            anchorOverlay,
          ] else ...[
            // 即時偵測到的白色踏板框（跳遠）
            const Positioned.fill(child: TakeoffBoardBoxOverlay()),
            // 已儲存的錨點一直留在畫面上（只畫在手機畫面，不會錄進影片），手機被碰到時一眼看出錨點跑掉
            if (anchors != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: SavedAnchorOverlay(
                    points: [for (final p in anchors.points) Offset(p.x, p.y)],
                  ),
                ),
              ),
            const Positioned.fill(child: CameraLevelOverlay()),
            if (state.status == RecordStatus.recording)
              const Positioned.fill(child: IgnorePointer(child: StartCountdownOverlay())),
          ],
        ],
      ),
    );
  }
}

/// Whether this camera has its anchors, in the room page.
class _AnchorStatusBadge extends StatelessWidget {
  const _AnchorStatusBadge({required this.isSet});

  final bool isSet;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: (isSet ? const Color(0xFF00BFA5) : Colors.deepOrange).withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: isSet ? const Color(0xFF00BFA5) : Colors.deepOrangeAccent,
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
          isSet ? Icons.my_location : Icons.warning_amber_rounded,
          size: 15,
          color: Colors.white,
        ),
        const SizedBox(width: 6),
        Text(
          isSet ? context.l10n.anchorSet : context.l10n.pleaseSetAnchorFullscreen,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: 'NotoSansTC',
          ),
        ),
      ],
    ),
  );
}

class _UploadingCover extends StatelessWidget {
  const _UploadingCover({required this.borderRadius});

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Colors.black54, borderRadius: borderRadius),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(color: Colors.white),
        const SizedBox(height: 8),
        Text(context.l10n.autoUploading, style: const TextStyle(color: Colors.white)),
      ],
    ),
  );
}

class _TurnPhoneHint extends StatelessWidget {
  const _TurnPhoneHint({required this.borderRadius});

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.3),
      borderRadius: borderRadius,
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
  );
}
