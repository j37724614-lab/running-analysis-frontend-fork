import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/room_readiness.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:toastification/toastification.dart';

/// The host's start and stop button in full screen. A room that is not ready does not start; the
/// host is told what is missing.
class FullScreenRecordButton extends ConsumerWidget {
  const FullScreenRecordButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRecording = ref.watch(
      recordControllerProvider.select((state) => state.status == RecordStatus.recording),
    );
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: isRecording ? Colors.black : Colors.red,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      onPressed: isRecording
          ? ref.read(recordControllerProvider.notifier).stopRecording
          : () => _start(context, ref),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isRecording ? Icons.stop : Icons.fiber_manual_record),
          const SizedBox(width: 8),
          Text(isRecording ? context.l10n.stopRecording : context.l10n.startRecording),
        ],
      ),
    );
  }

  void _start(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.read(recordControllerProvider);
    final controller = ref.read(recordControllerProvider.notifier);
    final room = RoomReadiness(state);
    String names(List<int> indexes) => indexes.map((i) => '${l10n.camera} ${i + 1}').join('、');

    if (state.runnerId == null) {
      _showNotice(context, l10n.pleaseSelectRunnerToRecord);
    } else if (room.duplicatedIndexes.isNotEmpty) {
      _showNotice(context, l10n.duplicateCameraPositionError(names(room.duplicatedIndexes)));
    } else if (!room.areAllConnected) {
      _showNotice(
        context,
        l10n.camerasNotAllConnected(room.connectedCount, state.expectedCameraCount),
      );
    } else if (!room.areAllReady) {
      final missing = [
        if (room.isHostNotReady) ...[
          if (!state.isPhysicallyReady) l10n.orientationLandscapeRequired,
          if (!state.anchorIsSet) l10n.pleaseSetAnchorFullscreen,
        ],
        if (room.notReadyIndexes.isNotEmpty)
          l10n.slavesNotReadyWarning(names(room.notReadyIndexes)),
      ];
      // nothing found: the server has not heard yet that this phone became ready
      if (missing.isEmpty) missing.add(l10n.pleaseSetAnchorFullscreen);
      controller.notifyNotReady();
      _showNotice(context, missing.join('\n'), isWarning: true);
    } else {
      controller.startRecording();
    }
  }

  void _showNotice(BuildContext context, String message, {bool isWarning = false}) {
    toastification.show(
      context: context,
      title: Text(
        isWarning ? 'Warning' : 'Error',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      description: Text(message),
      type: isWarning ? ToastificationType.warning : ToastificationType.error,
      style: ToastificationStyle.minimal,
      alignment: Alignment.bottomCenter,
      autoCloseDuration: const Duration(seconds: 4),
    );
  }
}
