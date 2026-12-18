import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/upload/upload_controller.dart';
import 'package:frontend/utils/download_helper/download_helper.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:intl/intl.dart';

/// This phone's queued, uploading, failed, and recently uploaded videos.
class UploadQueueCard extends ConsumerWidget {
  const UploadQueueCard({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runners = ref.watch(uploadRunnerListProvider).value ?? const <RunnerInfo>[];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(width: 2.5, color: Theme.of(context).primaryColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _QueueHeader(state: state),
          for (final item in state.uploadQueue)
            _UploadQueueItem(item: item, paused: state.pauseAutoUpload, runners: runners),
        ],
      ),
    );
  }
}

class _QueueHeader extends ConsumerWidget {
  const _QueueHeader({required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasWaiting = state.uploadQueue.any(
      (item) =>
          item.status == PendingUploadStatus.queued || item.status == PendingUploadStatus.failed,
    );
    final hasCompleted = state.uploadQueue.any(
      (item) => item.status == PendingUploadStatus.completed,
    );
    const pillShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18)));
    const smallBold = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);
    final controller = ref.read(recordControllerProvider.notifier);

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.video_library_rounded, size: 20, color: Color(0xFF1E40AF)),
            const SizedBox(width: 8),
            Text(
              '${context.l10n.uploadQueueTitle} (${state.uploadQueue.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (hasWaiting)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 34),
                  shape: pillShape,
                ),
                onPressed: state.isUploadingQueue ? null : controller.uploadAllQueued,
                icon: const Icon(Icons.cloud_upload_rounded, size: 15),
                label: Text(context.l10n.uploadAllQueued, style: smallBold),
              ),
            if (hasCompleted)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), shape: pillShape),
                onPressed: controller.clearCompletedQueueItems,
                icon: const Icon(Icons.cleaning_services_outlined, size: 14),
                label: Text(context.l10n.clearCompletedUploads, style: smallBold),
              ),
          ],
        ),
      ],
    );
  }
}

class _UploadQueueItem extends StatelessWidget {
  const _UploadQueueItem({required this.item, required this.paused, required this.runners});

  final PendingVideoUpload item;
  final bool paused;
  final List<RunnerInfo> runners;

  @override
  Widget build(BuildContext context) {
    final snapshot = item.snapshot;
    final runnerName = snapshot.runnerName?.isNotEmpty == true
        ? snapshot.runnerName!
        : runners.where((runner) => runner.id == snapshot.runnerId).firstOrNull?.name ?? 'Runner';
    final details = [
      DateFormat('HH:mm:ss').format(snapshot.recordedAt),
      '${item.sizeInMb.toStringAsFixed(1)} MB',
      if (snapshot.note.isNotEmpty) snapshot.note,
    ].join(' • ');
    final status = _statusAppearance(context, item.status, paused);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          _ItemTitle(item: item, runnerName: runnerName, appearance: status),
          Text(details, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
          if (item.error?.isNotEmpty == true)
            Text(
              item.error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.red),
            ),
          const SizedBox(height: 4),
          _ItemActions(item: item, runnerName: runnerName),
        ],
      ),
    );
  }
}

typedef _StatusAppearance = ({Color background, Color foreground, String label});

_StatusAppearance _statusAppearance(
  BuildContext context,
  PendingUploadStatus status,
  bool paused,
) => switch (status) {
  PendingUploadStatus.queued when paused => (
    background: const Color(0xFFFEF3C7),
    foreground: const Color(0xFF92400E),
    label: context.l10n.queueStatusPaused,
  ),
  PendingUploadStatus.queued => (
    background: const Color(0xFFE0F2FE),
    foreground: const Color(0xFF0369A1),
    label: context.l10n.queueStatusQueued,
  ),
  PendingUploadStatus.uploading => (
    background: const Color(0xFFDBEAFE),
    foreground: const Color(0xFF1D4ED8),
    label: context.l10n.queueStatusUploading,
  ),
  PendingUploadStatus.completed => (
    background: const Color(0xFFDCFCE7),
    foreground: const Color(0xFF15803D),
    label: context.l10n.queueStatusCompleted,
  ),
  PendingUploadStatus.failed => (
    background: const Color(0xFFFEE2E2),
    foreground: const Color(0xFFB91C1C),
    label: context.l10n.queueStatusFailed,
  ),
};

class _ItemTitle extends StatelessWidget {
  const _ItemTitle({required this.item, required this.runnerName, required this.appearance});

  final PendingVideoUpload item;
  final String runnerName;
  final _StatusAppearance appearance;

  @override
  Widget build(BuildContext context) {
    final snapshot = item.snapshot;
    final camera = cameraPositionName(
      context.l10n,
      snapshot.cameraIndex,
      role: longJumpCameraRole(
        isLongJump: snapshot.isLongJump,
        cameraIndex: snapshot.cameraIndex,
        cameraCount: snapshot.cameraCount,
      ),
    );
    return Row(
      children: [
        Expanded(
          child: Text(
            '$runnerName • $camera'
            '${snapshot.isLongJump ? ' • ${context.l10n.longJumpMode}' : ''}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: appearance.background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              if (item.status == PendingUploadStatus.uploading)
                SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(strokeWidth: 1.8, color: appearance.foreground),
                ),
              Text(
                appearance.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: appearance.foreground,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemActions extends ConsumerWidget {
  const _ItemActions({required this.item, required this.runnerName});

  final PendingVideoUpload item;
  final String runnerName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(recordControllerProvider.notifier);
    const buttonText = TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold);
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        if (item.status == PendingUploadStatus.queued || item.status == PendingUploadStatus.failed)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.black87,
              elevation: 0,
              minimumSize: const Size(0, 30),
              shape: buttonShape,
            ),
            onPressed: () => controller.uploadQueueItem(item.id),
            icon: const Icon(Icons.cloud_upload_outlined, size: 14),
            label: Text(
              item.status == PendingUploadStatus.failed
                  ? context.l10n.retryUpload
                  : context.l10n.uploadNow,
              style: buttonText,
            ),
          ),
        if (item.isPending)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 30), shape: buttonShape),
            onPressed: () => _saveBackup(context),
            icon: const Icon(Icons.download_rounded, size: 14),
            label: Text(context.l10n.saveVideoToLocal, style: buttonText),
          ),
        if (item.status != PendingUploadStatus.uploading)
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Colors.redAccent,
              minimumSize: const Size(0, 30),
            ),
            onPressed: () => controller.removeQueueItem(item.id),
            icon: const Icon(Icons.delete_outline, size: 15),
            label: Text(context.l10n.delete, style: buttonText),
          ),
      ],
    );
  }

  /// "下載備份" of a queued take. In the App the take is a file on the phone: it goes to Photos,
  /// which reads it from the file. Reading it into memory first (as the web download does) makes
  /// iOS close the App on a long take: 30 minutes of 1080p is several GB.
  Future<void> _saveBackup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final path = item.path;
    if (kIsWeb || path == null) {
      await saveBytesToFile(await item.readBytes(), item.backupFilename(runnerName));
      return;
    }
    final result = await photosBackup.save(path);
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          PhotosBackupResult.inPhotos => '已存一份到相簿。',
          PhotosBackupResult.pending => '存進相簿失敗，先留在 App 內，之後會自動再存。',
          PhotosBackupResult.failed => '存不了備份：手機空間可能不夠。',
        }),
      ),
    );
  }
}
