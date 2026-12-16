import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/analysis/analysis_run_controller.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/start_take.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The host's start, stop, upload, and failed-local-analysis controls.
class TakeControls extends ConsumerWidget {
  const TakeControls({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localAnalysisFailed = ref.watch(
      analysisRunControllerProvider.select(
        (analysis) => analysis.local.outcome == RunOutcome.failed,
      ),
    );

    return Column(
      spacing: 24,
      children: [
        if (state.analysisMode == AnalysisMode.local && localAnalysisFailed)
          const _FailedAnalysis(),
        if (state.status == RecordStatus.recording)
          _RecordingControls(state: state)
        else if (state.status == RecordStatus.uploading)
          state.analysisMode == AnalysisMode.local
              ? const _LocalAnalysisProgress()
              : const _UploadProgress()
        else
          _StartButton(state: state),
      ],
    );
  }
}

class _FailedAnalysis extends ConsumerWidget {
  const _FailedAnalysis();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysisState = ref.watch(analysisRunControllerProvider);
    return Column(
      spacing: 24,
      children: [
        Text(
          analysisState.local.lastEvent?.message ?? context.l10n.localAnalysisFailed,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
        ),
        FilledButton.tonal(
          onPressed: ref.read(recordControllerProvider.notifier).retryLocalAnalysis,
          child: Text(context.l10n.retryLocalAnalysis),
        ),
      ],
    );
  }
}

class _RecordingControls extends ConsumerWidget {
  const _RecordingControls({required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      spacing: 24,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SpinKitDoubleBounce(color: Colors.red, size: 20),
            const SizedBox(width: 8),
            Text(
              context.l10n.recordingInProgress,
              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          key: GuideKeys.recordButtonKey,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            minimumSize: const Size(180, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          ),
          onPressed: ref.read(recordControllerProvider.notifier).stopRecording,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              state.slowNetworkMode && state.analysisMode == AnalysisMode.server
                  ? context.l10n.stopRecordingAndQueue
                  : context.l10n.stopRecordingAndUpload,
              maxLines: 1,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}

/// This phone analyses the take itself.
class _LocalAnalysisProgress extends ConsumerWidget {
  const _LocalAnalysisProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(analysisRunControllerProvider).local.lastEvent;
    final progress = event?.progress;
    return Column(
      spacing: 24,
      children: [
        _WorkingTitle(event?.message ?? context.l10n.localAnalysisInProgress),
        if (progress != null) ...[
          const SizedBox(height: 10),
          SizedBox(width: 320, child: LinearProgressIndicator(value: progress)),
          const SizedBox(height: 4),
          Text('${(progress * 100).round()}%'),
        ],
        const SizedBox(height: 16),
        _WorkingButton(
          label: context.l10n.cancel,
          onPressed: ref.read(recordControllerProvider.notifier).cancelLocalAnalysis,
        ),
      ],
    );
  }
}

/// The room's cameras send their videos to the server.
class _UploadProgress extends ConsumerWidget {
  const _UploadProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      spacing: 24,
      children: [
        _WorkingTitle(context.l10n.autoUploading),
        const SizedBox(height: 16),
        _WorkingButton(label: context.l10n.autoUploading),
        // a camera that dropped out mid-upload would keep the room waiting
        TextButton(
          onPressed: ref.read(recordControllerProvider.notifier).stopWaitingForUploads,
          child: const Text('不等上傳，回到可錄影（影片會繼續在背景上傳）'),
        ),
      ],
    );
  }
}

class _WorkingTitle extends StatelessWidget {
  const _WorkingTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SpinKitDoubleBounce(color: Color(0xFF79A9EA), size: 20),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: Color(0xFF2A3E5C),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ],
    );
  }
}

/// Takes the start button's place meanwhile; without [onPressed] it only shows that work goes on.
class _WorkingButton extends StatelessWidget {
  const _WorkingButton({required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[400],
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        minimumSize: const Size(180, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          ),
          const SizedBox(width: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartButton extends ConsumerWidget {
  const _StartButton({required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(recordControllerProvider.notifier);
    return ElevatedButton(
      key: GuideKeys.recordButtonKey,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
        minimumSize: const Size(200, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      onPressed: () => startTakeIfReady(
        context,
        state: state,
        controller: controller,
        noRunnerNotice: l10n.selectRunnerRequired,
        notConnectedNotice: (connected, total) => '${l10n.cameraNotAssigned} ($connected/$total)',
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          l10n.startSyncRecording,
          maxLines: 1,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
