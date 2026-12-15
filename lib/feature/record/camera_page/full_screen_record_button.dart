import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/start_take.dart';
import 'package:frontend/utils/locale_provider.dart';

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
          : () => startTakeIfReady(
              context,
              state: ref.read(recordControllerProvider),
              controller: ref.read(recordControllerProvider.notifier),
              noRunnerNotice: context.l10n.pleaseSelectRunnerToRecord,
              notConnectedNotice: context.l10n.camerasNotAllConnected,
            ),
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
}
