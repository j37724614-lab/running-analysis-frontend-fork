import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/storage/storage_level.dart';
import 'package:frontend/feature/record/widget/host_gone_banner.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:toastification/toastification.dart';

/// Shows room-wide notices and control requests without changing its [child].
class RecordNotices extends ConsumerWidget {
  const RecordNotices({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(recordControllerProvider.notifier);

    ref.listen(recordControllerProvider.select((state) => state.isAllUploaded), (previous, next) {
      if (next && previous != true) {
        _showRecordToast(
          context,
          title: 'Success',
          description: l10n.uploadSuccess,
          type: ToastificationType.success,
          seconds: 4,
        );
      }
    });

    ref.listen(recordControllerProvider.select((state) => state.error), (previous, next) {
      if (next == null || next == previous) return;
      final notice = _errorNotice(context, next, ref.read(recordControllerProvider));
      _showErrorNotice(context, notice);
    });

    // This phone is running short of space: a take may not fit any more.
    ref.listen(recordControllerProvider.select((state) => state.myFreeStorageBytes), (
      previous,
      next,
    ) {
      if (next == null || StorageLevel.of(next) == StorageLevel.enough) return;
      if (previous != null && StorageLevel.of(previous) == StorageLevel.of(next)) return;
      _showStorageWarning(context, next);
    });

    // A camera was knocked or moved: its framing and anchors may no longer fit.
    ref.listen(recordControllerProvider.select((state) => state.levelAlert), (previous, next) {
      if (next == null || identical(next, previous)) return;
      _showLevelAlert(context, next);
    });

    // The room lost its host: a camera on a tripod may be in full screen, where the banner is not.
    ref.listen(recordControllerProvider.select((state) => state.hostGone), (previous, next) {
      if (next && previous != true) {
        _showRecordToast(
          context,
          title: '主控手機離開了',
          description: hostGoneMessage(ref.read(recordControllerProvider)),
          type: ToastificationType.warning,
          seconds: 10,
        );
      }
    });

    // The host changed the FPS; this camera already switched (and kept its anchor).
    ref.listen(recordControllerProvider.select((state) => state.fpsChangedNoticeTick), (
      previous,
      next,
    ) {
      if (next > 0 && next != previous) {
        _showRecordToast(
          context,
          title: 'FPS',
          description: l10n.hostChangedFps(ref.read(recordControllerProvider).fps),
          type: ToastificationType.info,
          seconds: 4,
        );
      }
    });

    // The host tried to start recording while this camera was not ready.
    ref.listen(recordControllerProvider.select((state) => state.notReadyAlertTick), (
      previous,
      next,
    ) {
      if (next > 0 && next != previous) {
        _showNotReadyWarning(context, ref.read(recordControllerProvider));
      }
    });

    ref.listen(recordControllerProvider.select((state) => state.pendingControlRequestFrom), (
      previous,
      next,
    ) {
      if (next != null) {
        _showControlRequestDialog(context, controller, next);
      }
    });

    return child;
  }
}

typedef _ErrorNotice = ({String message, bool isWarning, int seconds});

/// The error code of [RecordState.error] in words.
_ErrorNotice _errorNotice(BuildContext context, String errorCode, RecordState currentState) {
  final l10n = context.l10n;
  return switch (errorCode) {
    'controlDenied' => (message: l10n.controlDenied, isWarning: false, seconds: 4),
    'longJumpServerOnly' => (message: l10n.longJumpServerOnly, isWarning: false, seconds: 4),
    'kickedByHost' => (message: l10n.kickedByHost, isWarning: true, seconds: 4),
    final value when value.startsWith('missingCameras:') => (
      message:
          '這一趟相機 ${value.split(':').last} 沒有影片，不會自動分析。請重錄；'
          '之後也可以在「上傳 → 選擇紀錄」用已上傳的相機分析',
      isWarning: true,
      seconds: 4,
    ),
    final value when value.startsWith('recordOnlyMissing:') => (
      message: '這一趟相機 ${value.split(':').last} 沒有影片（純錄影）',
      isWarning: true,
      seconds: 6,
    ),
    'videoBackup:inPhotos' => (message: l10n.videoBackupInPhotos, isWarning: true, seconds: 10),
    'videoBackup:pending' => (message: l10n.videoBackupPending, isWarning: true, seconds: 10),
    'videoBackup:failed' => (message: l10n.videoBackupFailed, isWarning: false, seconds: 10),
    'masterLost' => (message: '主控手機離開超過 10 分鐘，伺服器已自動停止錄影', isWarning: true, seconds: 4),
    'roomClosed' => (message: '房間閒置超過 1 小時，已自動關閉', isWarning: true, seconds: 4),
    final value when value.startsWith('cameraFailed:') => (
      message: _cameraFailedMessage(value),
      isWarning: true,
      // a take to record again: long enough to be seen from the field
      seconds: 10,
    ),
    final value when value.startsWith('invalidCameraPosition:') => (
      message: l10n.invalidCameraPosition(
        int.tryParse(value.split(':').last) ?? currentState.expectedCameraCount,
      ),
      isWarning: false,
      seconds: 4,
    ),
    _ => (message: errorCode, isWarning: false, seconds: 4),
  };
}

void _showErrorNotice(BuildContext context, _ErrorNotice notice) {
  _showRecordToast(
    context,
    title: notice.isWarning ? 'Warning' : 'Error',
    description: notice.message,
    type: notice.isWarning ? ToastificationType.warning : ToastificationType.error,
    seconds: notice.seconds,
  );
}

/// `cameraFailed:camera:reason` (see RecordController._onCameraFailed) in words.
String _cameraFailedMessage(String notice) {
  final parts = notice.split(':');
  final camera = parts[1];
  return switch (parts.length > 2 ? parts[2] : '') {
    'uploadFailed' => '相機 $camera 上傳失敗：影片還在那台手機的待上傳佇列，網路恢復後按「通知所有裝置開始上傳」再傳',
    'startFailed' || 'missedTake' => '相機 $camera 沒有開始錄影，這一趟不會自動分析，請停止後重錄',
    _ => '相機 $camera 這一趟沒有影片，不會自動分析，請重錄',
  };
}

void _showStorageWarning(BuildContext context, int freeBytes) {
  final critical = StorageLevel.of(freeBytes) == StorageLevel.critical;
  _showRecordToast(
    context,
    title: '這台手機空間不足',
    description:
        '只剩 ${formatStorage(freeBytes)}，'
        '${critical ? '下一趟可能錄不完' : '錄久了可能會不夠'}，請刪掉不需要的照片或影片。',
    type: critical ? ToastificationType.error : ToastificationType.warning,
    seconds: 8,
  );
}

void _showLevelAlert(BuildContext context, CameraLevelAlert alert) {
  final camera = alert.cameraIndex == null ? '' : ' ${alert.cameraIndex! + 1}';
  final drift = alert.driftDegrees == null ? '' : ' ${alert.driftDegrees!.toStringAsFixed(1)}°';
  _showRecordToast(
    context,
    title: '錄影中相機$camera 被移動了',
    description: '水平儀偏了$drift，請確認取景，必要時重新標定錨點。',
    type: ToastificationType.warning,
    seconds: 8,
  );
}

void _showNotReadyWarning(BuildContext context, RecordState current) {
  final l10n = context.l10n;
  final prompt = current.recordOnly
      ? l10n.hostPromptRotateOnly
      : !current.isPhysicallyReady && !current.anchorIsSet
      ? l10n.hostPromptRotateAndAnchor
      : (!current.isPhysicallyReady ? l10n.hostPromptRotateOnly : l10n.hostPromptAnchorOnly);
  _showRecordToast(
    context,
    title: 'Warning',
    description: prompt,
    type: ToastificationType.warning,
    seconds: 4,
  );
}

void _showControlRequestDialog(
  BuildContext context,
  RecordController controller,
  String requesterId,
) {
  final l10n = context.l10n;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(l10n.controlTransferRequest),
      content: Text(l10n.controlTransferMessage(requesterId)),
      actions: [
        TextButton(
          onPressed: () {
            controller.respondControlRequest(requesterId, false);
            Navigator.of(context).pop();
          },
          child: Text(l10n.reject),
        ),
        ElevatedButton(
          onPressed: () {
            controller.respondControlRequest(requesterId, true);
            Navigator.of(context).pop();
          },
          child: Text(l10n.approve),
        ),
      ],
    ),
  );
}

void _showRecordToast(
  BuildContext context, {
  required String title,
  required String description,
  required ToastificationType type,
  required int seconds,
}) {
  toastification.show(
    context: context,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    description: Text(description),
    type: type,
    style: ToastificationStyle.minimal,
    alignment: Alignment.bottomCenter,
    autoCloseDuration: Duration(seconds: seconds),
  );
}
