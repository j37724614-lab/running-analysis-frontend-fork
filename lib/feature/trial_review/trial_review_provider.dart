import 'package:flutter/material.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/comparison_trails.dart';
import 'package:frontend/entities/knee_angles.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/entities/step_data.dart';
import 'package:frontend/entities/toe_path_data.dart';
import 'package:frontend/feature/trial_review/widget/trial_video_controller.dart';
import 'package:frontend/utils/api.dart';
import 'package:frontend/utils/api_retry.dart';
import 'package:frontend/utils/net_utils.dart';

final trialReviewSelectedRunnerIdProvider = StateProvider<String?>((ref) => null);

final trialReviewSelectedRunSessionIdProvider = StateProvider<String?>((ref) => null);

/// Run session ids selected for multi-trial comparison (in addition to the
/// currently open trial above).
final trialReviewComparisonIdsProvider = StateProvider<Set<String>>((ref) => {});

/// The analysis tabs beside the video, one question each. Order here is also the display order.
enum ReviewTab {
  jump,
  approach,
  knee,
  compare;

  String label(AppLocalizations l10n) => switch (this) {
    jump => l10n.reviewTabJump,
    approach => l10n.reviewTabApproach,
    knee => l10n.reviewTabKnee,
    compare => l10n.reviewTabCompare,
  };
}

/// The tab the user picked; kept while switching trials.
final reviewTabProvider = StateProvider<ReviewTab>((ref) => ReviewTab.jump);

/// The tabs a trial offers: the jump tab only when there is a jump (or a failed one) to show. It stays
/// while the result is loading or could not be read.
List<ReviewTab> availableReviewTabs(AsyncValue<LongJumpResult?> longJump) => [
  if (!longJump.hasValue || (longJump.value?.hasJumpDetails ?? false)) ReviewTab.jump,
  ReviewTab.approach,
  ReviewTab.knee,
  ReviewTab.compare,
];

final trialReviewStepsProvider = FutureProvider.autoDispose.family<StepsData, String>((
  ref,
  runSessionId,
) {
  final backend = ref.watch(backendProvider);
  return backend.getRunSessionSteps(runSessionId);
}, retry: apiRetry);

final trialReviewToePathProvider = FutureProvider.autoDispose.family<ToePathData, String>((
  ref,
  runSessionId,
) {
  final backend = ref.watch(backendProvider);
  return backend.getRunSessionToePath(runSessionId);
}, retry: apiRetry);

/// The trials picked under 比較其他試跳, their hip trails drawn into this trial's review videos.
/// Nothing is asked of the server until a trial is picked.
final trialReviewComparisonTrailsProvider = FutureProvider.autoDispose
    .family<ComparisonTrails, String>((ref, runSessionId) {
      final others = ref
          .watch(trialReviewComparisonIdsProvider)
          .where((id) => id != runSessionId)
          .toList();
      if (others.isEmpty) return const ComparisonTrails();
      return ref.watch(backendProvider).getRunSessionComparisonTrails(runSessionId, others);
    }, retry: apiRetry);

final trialReviewKneeAnglesProvider = FutureProvider.autoDispose.family<KneeAngles, String>((
  ref,
  runSessionId,
) {
  final backend = ref.watch(backendProvider);
  return backend.getRunSessionKneeAngles(runSessionId);
}, retry: apiRetry);

final topdownReviewCameraIndicesProvider = FutureProvider.autoDispose.family<List<int>, String>((
  ref,
  runSessionId,
) {
  final backend = ref.watch(backendProvider);
  return backend.getTopdownReviewCameraIndices(runSessionId);
}, retry: apiRetry);

/// New long-jump result of a trial; null when the trial has none (not a long-jump trial, or analysed
/// before the long-jump step existed -- the backend then answers `null`). Network or server errors are
/// errors (retried / refreshable), not "no result". Refetched when the session's status changes, so a
/// trial opened while still processing shows its result once done.
final longJumpResultProvider = FutureProvider.autoDispose.family<LongJumpResult?, String>((
  ref,
  runSessionId,
) async {
  ref.watch(videoInfoProvider(runSessionId).select((info) => info.value?.status));
  final response = await NetUtils().reqeustData<dynamic>(
    API.getRunSessionLongJump(runSessionId)[1],
  );
  if (response is! Map) return null;
  return LongJumpResult.fromJson(Map<String, dynamic>.from(response));
}, retry: apiRetry);

final trialVideoControllerProvider = FutureProvider.autoDispose
    .family<TrialVideoPlaybackController, String>((ref, runSessionId) async {
      // Only the camera count matters here: the 5 s status poll while a session is processing must not
      // tear down and recreate the video players.
      final cameraCount = await ref.watch(
        videoInfoProvider(runSessionId).selectAsync((info) => info.cameraCount),
      );
      final controller = await TrialVideoPlaybackController.create(
        runSessionId,
        cameraCount,
        ref: ref,
      );
      if (!ref.mounted) {
        // The trial was switched while the videos were loading.
        controller.dispose();
        throw StateError('trial video controller disposed while loading');
      }
      ref.onDispose(controller.dispose);
      // Long jump: stop the review camera where the athlete starts getting up. Applied whenever the
      // result arrives -- the video does not wait for it.
      ref.listen<AsyncValue<LongJumpResult?>>(longJumpResultProvider(runSessionId), (_, next) {
        final result = next.value;
        final end = result?.attemptEnd;
        if (end != null && !controller.isDisposed) {
          controller.setEndLimit(
            end.cameraIndex,
            Duration(microseconds: (end.overlayTimeS * Duration.microsecondsPerSecond).round()),
          );
        }
        final handoff = result?.handoff;
        if (!controller.isDisposed) {
          // New results select the synchronized review camera. Older multi-camera results use the
          // camera reached by the hand-off.
          final primaryCamera = result?.review?.cameraIndex ?? handoff?.toCamera;
          if (primaryCamera != null) controller.setPrimaryCamera(primaryCamera);

          // Multi-camera sequential playback switches cameras at the toe-off.
          if (handoff != null) {
            controller.setHandoff(
              handoff.fromCamera,
              Duration(microseconds: (handoff.fromTimeS * Duration.microsecondsPerSecond).round()),
              handoff.toCamera,
              Duration(microseconds: (handoff.toTimeS * Duration.microsecondsPerSecond).round()),
            );
          }
        }
      }, fireImmediately: true);
      return controller;
    }, retry: apiRetry);

/// `stepIndex` is now numbered globally across the whole trial (pipeline
/// side, see ankle_step_stride.py's step_index assignment), so it no longer
/// resets per camera. `timeSec` still resets near 0 at the start of each
/// camera's own clip, so it alone is not comparable across cameras. Cameras
/// are laid out sequentially along the runway (cam 0 = start, increasing
/// towards the board), so this sort (cam ascending, then `stepIndex`
/// ascending within a camera) matches true chronological order -- and is
/// equivalent to sorting by `stepIndex` alone now that it's global, but kept
/// explicit here in case that ever changes.
///
/// Assumes the last camera's last detected step is the board step -- true as
/// long as the camera keeps recording through take-off. Verify against a
/// real long-jump clip once available; if the recording is cut short before
/// the board, this will need to account for that instead.
List<StepSample> chronologicalSteps(StepsData data) {
  final steps = [...data.steps]
    ..sort((a, b) {
      final camCompare = a.cam.compareTo(b.cam);
      return camCompare != 0 ? camCompare : a.stepIndex.compareTo(b.stepIndex);
    });
  return steps;
}

/// Returns the cumulative footsteps that should be visible at the current
/// camera playback position. Completed earlier cameras remain on the runway;
/// the active camera reveals each landing when its video reaches [timeSec].
List<StepSample> visibleStepsAtPlayback(
  StepsData data, {
  required int activeCameraIndex,
  required Duration position,
}) {
  final positionSec = position.inMicroseconds / Duration.microsecondsPerSecond;
  return chronologicalSteps(data).where((step) {
    if (step.cam < activeCameraIndex) return true;
    if (step.cam > activeCameraIndex) return false;
    return step.timeSec <= positionSec;
  }).toList();
}

/// Running strides only: the long-jump `final_landing` row carries the jump
/// distance, which would dwarf every stride on a step-length axis.
List<StepSample> runningSteps(StepsData data) =>
    chronologicalSteps(data).where((step) => step.eventType != 'final_landing').toList();

int stepRank(List<StepSample> chronological, int stepIndex) {
  final pos = chronological.indexWhere((s) => s.stepIndex == stepIndex);
  return pos < 0 ? 0 : pos + 1;
}

/// The trial's official jump distance: `stepLengthM` on the terminal
/// camera's `final_landing` event, i.e. board step -> sand landing point.
/// Null for non-long-jump trials, or long-jump trials where landing
/// detection didn't fire (see `long_jump_final_landing` pipeline config).
double? jumpDistanceM(StepsData data) {
  for (final step in data.steps) {
    if (step.eventType == 'final_landing') return step.stepLengthM;
  }
  return null;
}

/// A fixed, distinct palette so a trial keeps the same color across the
/// legend, the comparison-picker checkboxes, and every chart it appears on
/// within one page load.
const _kTrialPalette = [
  Colors.blue,
  Colors.deepOrange,
  Colors.green,
  Colors.purple,
  Colors.teal,
  Colors.brown,
  Colors.pink,
  Colors.indigo,
];

Map<String, Color> assignTrialColors(List<String> trialIds) {
  return {
    for (var i = 0; i < trialIds.length; i++)
      trialIds[i]: _kTrialPalette[i % _kTrialPalette.length],
  };
}
