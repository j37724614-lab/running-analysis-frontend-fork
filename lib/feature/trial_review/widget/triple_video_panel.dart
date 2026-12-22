import 'package:flutter/material.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/comparison_trails_overlay.dart';
import 'package:frontend/feature/trial_review/widget/pit_follow.dart';
import 'package:frontend/feature/trial_review/widget/single_camera_panel.dart';
import 'package:frontend/feature/trial_review/widget/trial_video_controller.dart';
import 'package:frontend/feature/trial_review/widget/trial_review_error_view.dart';
import 'package:frontend/widget/async_value_widget.dart';

class TripleVideoPanel extends ConsumerWidget {
  final String runSessionId;

  const TripleVideoPanel({super.key, required this.runSessionId});

  /// The button shows the other camera, or goes back to the review camera alone.
  static String _cameraToggleLabel(BuildContext context, TrialVideoPlaybackController controller) {
    final l10n = context.l10n;
    if (controller.primaryCameraIsPit) {
      return controller.showAllCameras ? l10n.reviewPitCameraOnly : l10n.reviewShowApproachCamera;
    }
    return controller.showAllCameras ? l10n.reviewApproachCameraOnly : l10n.reviewShowPitCamera;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerAsync = ref.watch(trialVideoControllerProvider(runSessionId));

    return AsyncValueWidget(
      value: controllerAsync,
      loading: const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => TrialReviewErrorView(
        error: error,
        onRetry: () => ref.invalidate(trialVideoControllerProvider(runSessionId)),
      ),
      data: (controller) {
        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final cams = controller.visibleCameras;
            final follow = controller.pitFollow;
            return Column(
              // Reports its own size as "sum of children" rather than
              // "fill the incoming height constraint" -- safe either way:
              // with 2-3 cameras the inner Expanded still consumes whatever
              // bounded height the parent gives it (min vs max report the
              // same final size once that Expanded has claimed the rest);
              // with a single camera there's no Expanded child at all, and
              // the parent may not bound height in the first place (see
              // trial_review_page.dart's single-camera branch), so
              // reporting "max" there would try to size to an unbounded
              // height and crash.
              mainAxisSize: MainAxisSize.min,
              children: [
                // With the pit camera already under the runway camera there is nothing to toggle.
                if (controller.primaryCamera != null && follow == null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: controller.toggleAllCameras,
                      icon: Icon(
                        controller.showAllCameras ? Icons.visibility_off : Icons.videocam_outlined,
                      ),
                      label: Text(_cameraToggleLabel(context, controller)),
                    ),
                  ),
                if (cams.length > 1) ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: controller.playSequential,
                          icon: const Icon(Icons.playlist_play),
                          label: Text(
                            controller.hasHandoff
                                ? context.l10n.reviewSequentialHandoff
                                : context.l10n.reviewLoopInOrder,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: controller.pauseAll,
                        icon: const Icon(Icons.pause),
                        label: Text(context.l10n.reviewPauseAll),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(cams.length, (k) {
                      final i = cams[k];
                      final isCurrentSegment =
                          controller.mode == PlaybackMode.sequential && i == controller.activeIndex;
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          height: 4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: isCurrentSegment
                                ? Theme.of(context).primaryColor
                                : Colors.black12,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                ],
                // The flat crop ratio was tuned so that a *full* 3-camera
                // stack just fits its allotted height (that's the whole
                // reason it's so flat -- see single_camera_panel.dart).
                // Every camera needs the same natural height for a given
                // width regardless of how many there are, so with fewer
                // than 3 cameras that same per-camera height was already
                // proven to fit -- no need to stretch/divide the allotted
                // height evenly and paint extra black background around
                // what's left over. Only the full 3-camera case still needs
                // to stretch-and-shrink-to-fit, since that's the one
                // configuration the height budget is actually tight for.
                if (cams.length < 3)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: List.generate(cams.length, (k) {
                      final i = cams[k];
                      return Padding(
                        padding: EdgeInsets.only(top: k == 0 ? 0 : 6),
                        child: SingleCameraPanel(
                          cameraIndex: i,
                          manager: controller.managers[i],
                          isActive:
                              i == controller.activeIndex &&
                              controller.managers[i].controller.value.isPlaying,
                          onTogglePlayback: () => controller.toggleSingle(i),
                          fillAvailableHeight: false,
                          fullFrame: cams.length == 1,
                          speed: controller.speed,
                          onSpeedChanged: controller.setSpeed,
                          onStepFrame: (frames) => controller.stepFrame(i, frames),
                          endLimit: controller.limitFor(i),
                          onScrub: (position) => controller.scrubTo(i, position),
                          hint: i == controller.activeIndex ? controller.hint : null,
                          hintSerial: i == controller.activeIndex ? controller.hintSerial : 0,
                          videoOverlay: ComparisonTrailsOverlay(
                            runSessionId: runSessionId,
                            cameraIndex: i,
                          ),
                        ),
                      );
                    }),
                  )
                else
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(cams.length, (k) {
                        final i = cams[k];
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: k == 0 ? 0 : 6),
                            child: SingleCameraPanel(
                              cameraIndex: i,
                              manager: controller.managers[i],
                              isActive:
                                  i == controller.activeIndex &&
                                  controller.managers[i].controller.value.isPlaying,
                              onTogglePlayback: () => controller.toggleSingle(i),
                              speed: controller.speed,
                              onSpeedChanged: controller.setSpeed,
                              onStepFrame: (frames) => controller.stepFrame(i, frames),
                              endLimit: controller.limitFor(i),
                              onScrub: (position) => controller.scrubTo(i, position),
                              hint: i == controller.activeIndex ? controller.hint : null,
                              hintSerial: i == controller.activeIndex ? controller.hintSerial : 0,
                              videoOverlay: ComparisonTrailsOverlay(
                                runSessionId: runSessionId,
                                cameraIndex: i,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                if (follow != null) ...[
                  const SizedBox(height: 8),
                  _PitFollowPanel(
                    runSessionId: runSessionId,
                    controller: controller,
                    follow: follow,
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

/// The pit camera under the runway camera, at the same moment: smaller, without its own controls
/// (a click plays / pauses both, through the runway camera).
class _PitFollowPanel extends StatelessWidget {
  final String runSessionId;
  final TrialVideoPlaybackController controller;
  final PitFollow follow;

  const _PitFollowPanel({
    required this.runSessionId,
    required this.controller,
    required this.follow,
  });

  @override
  Widget build(BuildContext context) {
    final panel = SingleCameraPanel(
      cameraIndex: follow.follower,
      manager: controller.managers[follow.follower],
      isActive: false,
      onTogglePlayback: () => controller.toggleSingle(follow.leader),
      fillAvailableHeight: false,
      fullFrame: true,
      speed: controller.speed,
      showControls: false,
      clickPlays: controller.managers[follow.leader],
      label: context.l10n.reviewPitFollowLabel((follow.follower + 1).toString()),
      videoOverlay: ComparisonTrailsOverlay(
        runSessionId: runSessionId,
        cameraIndex: follow.follower,
      ),
    );
    return LayoutBuilder(
      // Narrow screens need the whole width to see the landing.
      builder: (context, box) => box.maxWidth < 600
          ? panel
          : Center(child: FractionallySizedBox(widthFactor: 0.75, child: panel)),
    );
  }
}
