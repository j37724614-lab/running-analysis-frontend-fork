import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/failed_attempt_view.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/measured_jump_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/api.dart';
import 'package:frontend/utils/locale_provider.dart';

class LongJumpResultCard extends ConsumerStatefulWidget {
  final String runSessionId;

  const LongJumpResultCard({super.key, required this.runSessionId});

  @override
  ConsumerState<LongJumpResultCard> createState() => _LongJumpResultCardState();
}

class _LongJumpResultCardState extends ConsumerState<LongJumpResultCard> {
  bool _showIssues = false;

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(longJumpResultProvider(widget.runSessionId)).value;
    if (result == null) return const SizedBox.shrink();
    final token = ref.read(authProvider).token;
    String withToken(String url) => token != null && token.isNotEmpty ? '$url?token=$token' : url;
    final imageUrl = withToken(API.runSessionLongJumpLandingImage(widget.runSessionId));
    final takeoffImageUrl = result.hasTakeoffImage
        ? withToken(API.runSessionLongJumpTakeoffImage(widget.runSessionId))
        : null;

    return LongJumpResultView(
      result: result,
      imageUrl: imageUrl,
      takeoffImageUrl: takeoffImageUrl,
      showIssues: _showIssues,
      onToggleIssues: () => setState(() => _showIssues = !_showIssues),
    );
  }
}

/// Stateless body, so it can be previewed with fixture data.
class LongJumpResultView extends StatelessWidget {
  final LongJumpResult result;
  final String? imageUrl;

  /// Zoomed take-off board (foul evidence); null when the board was not found.
  final String? takeoffImageUrl;
  final bool showIssues;
  final VoidCallback? onToggleIssues;

  const LongJumpResultView({
    super.key,
    required this.result,
    this.imageUrl,
    this.takeoffImageUrl,
    this.showIssues = false,
    this.onToggleIssues,
  });

  @override
  Widget build(BuildContext context) {
    final issues = result.issues;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LongJumpColors.line),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(result: result, onTap: onToggleIssues, expanded: showIssues),
            if (showIssues && issues.isNotEmpty) _IssueList(issues: issues),
            const SizedBox(height: 14),
            if (result.jumped)
              MeasuredJumpView(result: result, imageUrl: imageUrl, takeoffImageUrl: takeoffImageUrl)
            else if (result.failure != null)
              FailedAttemptView(failure: result.failure!, imageUrl: imageUrl)
            else
              Text(
                context.l10n.reviewTrackingUnavailable,
                style: TextStyle(color: LongJumpColors.ink2),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final LongJumpResult result;
  final VoidCallback? onTap;
  final bool expanded;

  const _Header({required this.result, this.onTap, required this.expanded});

  @override
  Widget build(BuildContext context) {
    final issueCount = result.issues.length;
    final behind = result.takeoffBehindLineM;
    // without a detected board the line position is only estimated from the pit calibration
    final suspected = result.isJump && result.takeoff == null && behind != null && behind < 0;
    final (label, icon, color) = switch (result.status) {
      'foul' => (context.l10n.reviewFoulOverLine, Icons.flag, LongJumpColors.bad),
      'jump' when suspected => (
        context.l10n.reviewPossibleFoul,
        Icons.flag_outlined,
        LongJumpColors.warn,
      ),
      'jump' when result.takeoff == null => (
        context.l10n.reviewLineNotJudged,
        Icons.check_circle_outline,
        LongJumpColors.ink2,
      ),
      'jump' => (context.l10n.reviewValidJump, Icons.check_circle, LongJumpColors.good),
      'no_takeoff' => (context.l10n.reviewNoTakeoff, Icons.do_not_disturb_on, LongJumpColors.warn),
      'tracking_lost' => (context.l10n.reviewCannotAnalyze, Icons.help, LongJumpColors.muted),
      _ => (context.l10n.analysisFailedTitle, Icons.error, LongJumpColors.muted),
    };
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      spacing: 10,
      runSpacing: 6,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.l10n.reviewLongJumpAnalysis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: LongJumpColors.ink,
              ),
            ),
            _Pill(label: label, icon: icon, color: color, filled: true),
          ],
        ),
        if (issueCount == 0)
          _Pill(
            label: context.l10n.reviewGoodData,
            icon: Icons.verified,
            color: LongJumpColors.good,
          )
        else
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: _Pill(
              label: context.l10n.reviewIssues(issueCount),
              icon: expanded ? Icons.expand_less : Icons.expand_more,
              color: LongJumpColors.warn,
            ),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;

  const _Pill({required this.label, required this.icon, required this.color, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color.withAlpha(26) : Colors.transparent,
        border: Border.all(color: color.withAlpha(filled ? 0 : 90)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _IssueList extends StatelessWidget {
  final List<String> issues;

  const _IssueList({required this.issues});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final issue in issues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                '• ${_warningText(context.l10n, issue)}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF78350F), height: 1.4),
              ),
            ),
        ],
      ),
    );
  }
}

String _warningText(AppLocalizations l10n, String code) => switch (code) {
  'no_pit_calibration' => l10n.reviewWarningNoPitCalibration,
  'landing_before_pit_edge' => l10n.reviewWarningLandingBeforePitEdge,
  'invalid_timestamps' => l10n.reviewWarningInvalidTimestamps,
  'landing_outside_calibration' => l10n.reviewWarningLandingOutsideCalibration,
  'calibration_inconsistent' => l10n.reviewWarningCalibrationInconsistent,
  'takeoff_toe_off_board' => l10n.reviewWarningTakeoffToeOffBoard,
  'no_takeoff_toe' => l10n.reviewWarningNoTakeoffToe,
  'no_landing_heel' => l10n.reviewWarningNoLandingHeel,
  'no_sand_landing' => l10n.reviewWarningNoSandLanding,
  'takeoff_near_line' => l10n.reviewWarningTakeoffNearLine,
  'board_offset_mismatch' => l10n.reviewWarningBoardOffsetMismatch,
  'sand_mark_far_behind_heel' => l10n.reviewWarningSandMarkFarBehindHeel,
  'segmentation_unavailable' => l10n.reviewWarningSegmentationUnavailable,
  'sand_trace_unconfirmed' => l10n.reviewWarningSandTraceUnconfirmed,
  'sand_trace_occluded' => l10n.reviewWarningSandTraceOccluded,
  'board_partly_covered' => l10n.reviewWarningBoardPartlyCovered,
  'too_few_pose_frames' => l10n.reviewWarningTooFewPoseFrames,
  'run_direction_mismatch' => l10n.reviewWarningRunDirectionMismatch,
  'front_camera_events_disagree' => l10n.reviewWarningFrontCameraEventsDisagree,
  'front_camera_sync_disagrees' => l10n.reviewWarningFrontCameraSyncDisagrees,
  'approach_board_step_not_seen_by_runway_camera' =>
    l10n.reviewWarningApproachBoardStepNotSeenByRunwayCamera,
  'approach_runway_partial' => l10n.reviewWarningApproachRunwayPartial,
  'approach_runway_no_homography' => l10n.reviewWarningApproachRunwayNoHomography,
  'approach_runway_no_pose' => l10n.reviewWarningApproachRunwayNoPose,
  'approach_from_board_step_not_line' => l10n.reviewWarningApproachFromBoardStepNotLine,
  _ => code,
};
