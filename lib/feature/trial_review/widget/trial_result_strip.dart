import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/board_loss_detail.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_tab.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:intl/intl.dart';

/// The outcome of the open trial, above the video and the analysis tabs: the result, its verdict and the
/// few numbers behind it. The only place the page shows them large.
class TrialResultStrip extends ConsumerWidget {
  final String runSessionId;

  const TrialResultStrip({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infoAnswer = ref.watch(videoInfoProvider(runSessionId));
    final info = infoAnswer.value;
    final date = info == null ? null : DateFormat('yyyy/MM/dd HH:mm').format(info.date);
    final verdict = ref.watch(longJumpResultProvider(runSessionId));
    final longJump = verdict.value;
    if (longJump != null) {
      return LongJumpResultStrip(
        result: longJump,
        date: date,
        takeoffImageUrl: longJumpImageUrls(ref, runSessionId, longJump).takeoff,
      );
    }

    final steps = ref.watch(trialReviewStepsProvider(runSessionId)).value;
    final distance = info?.longJumpDistanceM ?? (steps == null ? null : jumpDistanceM(steps));
    // too early to say whether this is a long jump at all
    if (info == null && !infoAnswer.hasError && distance == null) return const SizedBox.shrink();
    final metrics = [
      if (info?.avgStepLength case final average?)
        _Metric(
          label: context.l10n.reviewAvgStepLength,
          value: average.toStringAsFixed(2),
          unit: 'm',
        ),
      if (steps?.avgCadenceSpm case final cadence?)
        _Metric(
          label: context.l10n.reviewAvgCadence,
          value: cadence.toStringAsFixed(2),
          unit: 'spm',
        ),
    ];
    final mayBeLongJump =
        info == null || info.isLongJump || info.longJumpStatus != null || distance != null;
    if ((verdict.isLoading || verdict.hasError) && mayBeLongJump) {
      // The distance is known before the verdict: shown, and said to be unjudged.
      return _VerdictPendingStrip(
        date: date,
        distance: distance,
        metrics: metrics,
        isFoul: info?.longJumpStatus == 'foul',
        // a retry the user asked for shows as loading; one still waited for, as failed
        hasFailed: verdict.hasError && (!verdict.isLoading || verdict.retrying),
        onRetry: () => ref.invalidate(longJumpResultProvider(runSessionId)),
      );
    }

    // Not a long jump, or analysed before the long-jump result existed (its final_landing step).
    return _Strip(
      label: distance == null ? context.l10n.reviewTrial : context.l10n.reviewJumpDistance,
      date: date,
      value: distance?.toStringAsFixed(2),
      metrics: metrics,
    );
  }
}

/// A long jump whose result is still loading or could not be read.
class _VerdictPendingStrip extends StatelessWidget {
  final String? date;
  final double? distance;
  final List<Widget> metrics;

  /// The trial's basic data already says it was a foul.
  final bool isFoul;
  final bool hasFailed;
  final VoidCallback onRetry;

  const _VerdictPendingStrip({
    required this.date,
    required this.distance,
    required this.metrics,
    required this.isFoul,
    required this.hasFailed,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Strip(
      label: distance == null ? l10n.reviewAttemptResult : l10n.reviewJumpDistance,
      date: date,
      value: distance?.toStringAsFixed(2),
      verdict: isFoul
          ? _Pill(
              label: l10n.reviewFoulOverLine,
              icon: Icons.flag,
              color: LongJumpColors.bad,
              filled: true,
            )
          : hasFailed
          ? _Pill(
              label: l10n.reviewVerdictFailed,
              icon: Icons.error_outline,
              color: LongJumpColors.warn,
            )
          : _Pill(
              label: l10n.reviewVerdictLoading,
              icon: Icons.hourglass_empty,
              color: LongJumpColors.ink2,
            ),
      metrics: metrics,
      trailing: hasFailed
          ? TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.reviewRetry),
            )
          : null,
      notes: [if (hasFailed) isFoul ? l10n.reviewJumpDetailsFailed : l10n.reviewVerdictFailedNote],
    );
  }
}

/// The strip of a long-jump trial; takes the result itself, so it can be shown with fixture data.
class LongJumpResultStrip extends StatefulWidget {
  final LongJumpResult result;
  final String? date;

  /// Zoomed take-off board, for the board-loss detail; null when the board was not found.
  final String? takeoffImageUrl;

  const LongJumpResultStrip({super.key, required this.result, this.date, this.takeoffImageUrl});

  @override
  State<LongJumpResultStrip> createState() => _LongJumpResultStripState();
}

class _LongJumpResultStripState extends State<LongJumpResultStrip> {
  // Without a result the reasons are the result: open from the start.
  late bool _showIssues = !widget.result.hasJumpDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = widget.result;
    final failure = r.jumped ? null : r.failure;
    final distance = r.isFoul ? r.headlineM : r.officialM;
    return _Strip(
      label: r.isFoul
          ? l10n.reviewDistanceFromLine
          : r.jumped
          ? l10n.reviewOfficialResult
          : l10n.reviewAttemptResult,
      date: widget.date,
      value: r.jumped ? distance?.toStringAsFixed(2) ?? '—' : null,
      verdict: _verdict(l10n),
      metrics: failure != null ? _failureMetrics(l10n, failure) : _jumpMetrics(l10n),
      trailing: r.issues.isEmpty
          ? _Pill(label: l10n.reviewGoodData, icon: Icons.verified, color: LongJumpColors.good)
          : InkWell(
              onTap: () => setState(() => _showIssues = !_showIssues),
              borderRadius: BorderRadius.circular(20),
              child: _Pill(
                label: l10n.reviewIssues(r.issues.length),
                icon: _showIssues ? Icons.expand_less : Icons.expand_more,
                color: LongJumpColors.warn,
              ),
            ),
      notes: [
        if (r.isFoul) l10n.reviewFoulNoResult,
        if (r.isFoul && (r.takeoff?.uncertain ?? false)) l10n.reviewNearLineCaution,
        if (r.isJump && r.takeoff == null) l10n.reviewBoardNotFound,
        if (!r.hasJumpDetails) l10n.reviewTrackingUnavailable,
      ],
      footer: _showIssues && r.issues.isNotEmpty ? _IssueList(issues: r.issues) : null,
    );
  }

  Widget _verdict(AppLocalizations l10n) {
    final r = widget.result;
    final behind = r.takeoffBehindLineM;
    // without a detected board the line position is only estimated from the pit calibration
    final suspected = r.isJump && r.takeoff == null && behind != null && behind < 0;
    final (label, icon, color) = switch (r.status) {
      'foul' => (l10n.reviewFoulOverLine, Icons.flag, LongJumpColors.bad),
      'jump' when suspected => (l10n.reviewPossibleFoul, Icons.flag_outlined, LongJumpColors.warn),
      'jump' when r.takeoff == null => (
        l10n.reviewLineNotJudged,
        Icons.check_circle_outline,
        LongJumpColors.ink2,
      ),
      'jump' => (l10n.reviewValidJump, Icons.check_circle, LongJumpColors.good),
      'no_takeoff' => (l10n.reviewNoTakeoff, Icons.do_not_disturb_on, LongJumpColors.warn),
      'tracking_lost' => (l10n.reviewCannotAnalyze, Icons.help, LongJumpColors.ink2),
      _ => (l10n.analysisFailedTitle, Icons.error, LongJumpColors.ink2),
    };
    return _Pill(label: label, icon: icon, color: color, filled: true, large: !r.jumped);
  }

  List<Widget> _jumpMetrics(AppLocalizations l10n) {
    final r = widget.result;
    if (!r.jumped) return const [];
    final behind = r.takeoffBehindLineM;
    return [
      if (r.isFoul || (behind != null && behind < 0))
        _Metric(
          label: l10n.reviewOverLine,
          value: behind == null || behind >= 0 ? '—' : '${(behind.abs() * 100).round()}',
          unit: 'cm',
          note: r.isFoul ? l10n.reviewToeCrossedLine : l10n.reviewSuspectedFoul,
          color: r.isFoul ? LongJumpColors.bad : LongJumpColors.warn,
        )
      else
        _Metric(
          label: l10n.reviewBoardLoss,
          value: behind == null ? '—' : '${(behind * 100).round()}',
          unit: 'cm',
          note: l10n.reviewPointToLine,
          onTap: behind == null || r.officialM == null
              ? null
              : () => showBoardLossDetail(context, r, takeoffImageUrl: widget.takeoffImageUrl),
        ),
      if (!(r.approach?.notMeasured ?? false))
        _Metric(
          label: l10n.reviewApproachSpeed,
          value: twoDecimals(r.approach?.speedMps),
          unit: 'm/s',
          note: _approachNote(l10n, r.approach?.strideLengthsM ?? const []),
        ),
      _Metric(
        label: l10n.reviewFlightTime,
        value: twoDecimals(r.flightTimeS),
        unit: 's',
        note: l10n.reviewToeOffToSand,
      ),
    ];
  }

  List<Widget> _failureMetrics(AppLocalizations l10n, LongJumpFailure f) {
    final last = f.lastContactBeforeLine;
    final metres = last?.inMetres ?? false;
    return [
      _Metric(
        label: l10n.reviewLongestAirborne,
        value: twoDecimals(f.longestAirborneS),
        unit: 's',
        note: l10n.reviewAirborneRequired(twoDecimals(f.requiredAirborneS)),
        color: LongJumpColors.warn,
      ),
      _Metric(
        label: l10n.reviewFinalStepClearance,
        value: last == null ? '—' : last.distance.toStringAsFixed(metres ? 2 : 0),
        unit: metres ? 'm' : 'px',
        note: l10n.reviewFinalContactBeforeLine,
      ),
      _Metric(
        label: l10n.reviewPastLine,
        value: f.contactsPastLine?.toString() ?? '—',
        unit: l10n.reviewStepUnit,
        note: l10n.reviewContinuedIntoPit,
      ),
      if (!f.runUpNotMeasured)
        _Metric(
          label: l10n.reviewApproachSpeed,
          value: twoDecimals(f.approachSpeedMps),
          unit: 'm/s',
          note: l10n.reviewApproachBeforeLine,
        ),
    ];
  }
}

/// Approach-speed caption: how many of the last three strides were measured.
String _approachNote(AppLocalizations l10n, List<double> strides) {
  final n = strides.where((v) => v > 0).length;
  if (n == 0) return l10n.reviewCannotMeasure;
  return n >= 3 ? l10n.reviewLastThreeAverage : l10n.reviewLastStepsAverage(n);
}

class _Strip extends StatelessWidget {
  final String label;
  final String? date;

  /// The big number, in metres; null when the trial has none.
  final String? value;
  final Widget? verdict;
  final List<Widget> metrics;
  final Widget? trailing;
  final List<String> notes;
  final Widget? footer;

  const _Strip({
    required this.label,
    this.date,
    this.value,
    this.verdict,
    this.metrics = const [],
    this.trailing,
    this.notes = const [],
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final headline = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          date == null ? label : '$label　$date',
          style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2),
        ),
        const SizedBox(height: 2),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (value != null)
              Text.rich(
                TextSpan(
                  text: value,
                  children: const [
                    TextSpan(
                      text: ' m',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: LongJumpColors.ink2,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: LongJumpColors.ink,
                  height: 1.1,
                  fontFeatures: tabularDigits,
                ),
              ),
            ?verdict,
          ],
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LongJumpColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              const gap = 12.0;
              if (box.maxWidth >= 700) {
                return Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 32,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [headline, ...metrics],
                      ),
                    ),
                    if (trailing != null) ...[const SizedBox(width: gap), trailing!],
                  ],
                );
              }
              // Phones: the metrics in even columns under the headline.
              final columns = metrics.length == 4 ? 2 : 3;
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  headline,
                  if (metrics.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: gap,
                      runSpacing: 10,
                      children: [for (final m in metrics) SizedBox(width: width, child: m)],
                    ),
                  ],
                  if (trailing != null) ...[const SizedBox(height: 10), trailing!],
                ],
              );
            },
          ),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(note, style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2)),
            ),
          ?footer,
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final String? note;
  final Color color;

  /// Tapping the number opens its detail (null: not tappable).
  final VoidCallback? onTap;

  const _Metric({
    required this.label,
    required this.value,
    required this.unit,
    this.note,
    this.color = LongJumpColors.ink,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: LongJumpColors.ink2);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label, style: small)),
            if (onTap != null)
              const Icon(Icons.chevron_right, size: 16, color: LongJumpColors.ink2),
          ],
        ),
        Text.rich(
          TextSpan(
            text: value,
            children: [TextSpan(text: ' $unit', style: small)],
          ),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: color,
            fontFeatures: tabularDigits,
          ),
        ),
        if (note != null)
          Text(note!, style: const TextStyle(fontSize: 11, color: LongJumpColors.ink2)),
      ],
    );
    if (onTap == null) return body;
    return InkWell(borderRadius: BorderRadius.circular(8), onTap: onTap, child: body);
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;

  /// The verdict is the headline itself (no distance to show).
  final bool large;

  const _Pill({
    required this.label,
    required this.icon,
    required this.color,
    this.filled = false,
    this.large = false,
  });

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
          Icon(icon, size: large ? 22 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: large ? 22 : 12, fontWeight: FontWeight.w600, color: color),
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
