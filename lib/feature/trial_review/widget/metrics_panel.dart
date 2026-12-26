import 'package:flutter/material.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/entities/step_data.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/knee_angles_card.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_tab.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/result_parts.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/stride_rhythm.dart';
import 'package:frontend/feature/trial_review/widget/multi_trial_step_length_chart.dart';
import 'package:frontend/feature/trial_review/widget/step_length_frequency_chart.dart';
import 'package:frontend/feature/trial_review/widget/step_lateral_path_chart.dart';
import 'package:frontend/feature/trial_review/widget/trial_selector_view.dart';
import 'package:frontend/feature/trial_review/widget/trial_review_error_view.dart';
import 'package:frontend/widget/async_value_widget.dart';

/// The body of one analysis tab beside the video. The trials ticked under 比較 also appear in the knee
/// tab and as trails over the video.
class MetricsPanel extends ConsumerWidget {
  final String runSessionId;
  final ReviewTab tab;

  /// The trial's long-jump result; no value while it loads, null for other trials.
  final AsyncValue<LongJumpResult?> longJump;

  const MetricsPanel({
    super.key,
    required this.runSessionId,
    required this.tab,
    required this.longJump,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stepsAsync = ref.watch(trialReviewStepsProvider(runSessionId));
    final runnerId = ref.watch(trialReviewSelectedRunnerIdProvider);
    final comparisonIds = ref.watch(trialReviewComparisonIdsProvider);
    final playbackController = ref.watch(trialVideoControllerProvider(runSessionId)).value;

    final allTrialIds = [runSessionId, ...comparisonIds];
    final trialColors = assignTrialColors(allTrialIds);
    final trialLabels = {
      for (final id in allTrialIds)
        id: id == runSessionId ? context.l10n.reviewCurrentTrial : id.substring(0, 8),
    };

    // Watch steps for every selected trial; charts render with whichever
    // have resolved so far rather than blocking on the slowest one. The knee
    // angles are watched here too, so changing tabs does not load them again.
    final trialSteps = <String, StepsData>{};
    for (final id in allTrialIds) {
      final value = ref.watch(trialReviewStepsProvider(id)).value;
      if (value != null) trialSteps[id] = value;
      ref.watch(trialReviewKneeAnglesProvider(id));
    }

    final stepsError = stepsAsync.hasError
        ? TrialReviewErrorView(
            error: stepsAsync.error!,
            onRetry: () => ref.invalidate(trialReviewStepsProvider(runSessionId)),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (tab) {
        ReviewTab.jump => [_jump(ref)],
        ReviewTab.approach => [
          ..._runUp(longJump.value),
          if (stepsError != null)
            stepsError
          else ...[
            AsyncValueWidget(
              value: stepsAsync,
              loading: const _LoadingCard(),
              data: (StepsData steps) => StepLengthFrequencyChart(
                runSessionId: runSessionId,
                data: steps,
                // other trials have it in the strip above
                avgStepLengthM: longJump.value == null ? null : steps.avgStepLengthM,
              ),
            ),
            const SizedBox(height: 12),
            AsyncValueWidget(
              value: stepsAsync,
              loading: const _LoadingCard(),
              data: (StepsData steps) =>
                  StepLateralPathChart(data: steps, playbackController: playbackController),
            ),
          ],
        ],
        ReviewTab.knee => [
          KneeAnglesPanel(
            runSessionId: runSessionId,
            trialIds: allTrialIds,
            trialColors: trialColors,
            trialLabels: trialLabels,
          ),
        ],
        ReviewTab.compare => [
          if (runnerId != null) ...[
            TrialSelectorView(runnerId: runnerId, currentRunSessionId: runSessionId),
            const SizedBox(height: 12),
          ],
          stepsError ??
              MultiTrialStepLengthChart(
                currentRunSessionId: runSessionId,
                trials: trialSteps,
                trialColors: trialColors,
                trialLabels: trialLabels,
              ),
        ],
      },
    );
  }

  Widget _jump(WidgetRef ref) {
    final result = longJump.value;
    if (result != null) {
      final images = longJumpImageUrls(ref, runSessionId, result);
      return LongJumpTab(result: result, imageUrl: images.landing, takeoffImageUrl: images.takeoff);
    }
    if (longJump.hasError) {
      return TrialReviewErrorView(
        error: longJump.error!,
        onRetry: () => ref.invalidate(longJumpResultProvider(runSessionId)),
      );
    }
    return const _LoadingCard();
  }

  /// The strides measured against the board, or why there are none.
  List<Widget> _runUp(LongJumpResult? result) {
    final failure = result?.failure;
    final approach = result?.approach;
    final strides = approach?.strideLengthsM ?? failure?.approachStrideLengthsM ?? const <double>[];
    if ((approach?.notMeasured ?? false) || (failure?.runUpNotMeasured ?? false)) {
      return const [LongJumpCard(child: RunUpNotMeasured())];
    }
    if (!strides.any((v) => v > 0)) return const [];
    return [
      LongJumpCard(
        child: StrideRhythm(strides: strides, judge: result!.jumped),
      ),
    ];
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: const CircularProgressIndicator(),
    );
  }
}
