import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/utils/api_retry.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/utils/api.dart';
import 'package:frontend/utils/net_utils.dart';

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

// ── Design tokens ────────────────────────────────────────────

const _ink = Color(0xFF111827);
const _ink2 = Color(0xFF4B5563);
const _muted = Color(0xFF9CA3AF);
const _line = Color(0xFFE5E7EB);
const _tile = Color(0xFFF8FAFC);
const _good = Color(0xFF15803D);
const _warn = Color(0xFFB45309);
const _bad = Color(0xFFB91C1C);
const _runway = Color(0xFFE8B4A0);
const _sand = Color(0xFFF1E3C4);
const _landing = Color(0xFF1D4ED8);
const _tabular = [ui.FontFeature.tabularFigures()];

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
  'approach_board_step_not_seen_by_runway_camera' =>
    l10n.reviewWarningApproachBoardStepNotSeenByRunwayCamera,
  'approach_runway_partial' => l10n.reviewWarningApproachRunwayPartial,
  'approach_runway_no_homography' => l10n.reviewWarningApproachRunwayNoHomography,
  'approach_runway_no_pose' => l10n.reviewWarningApproachRunwayNoPose,
  'approach_from_board_step_not_line' => l10n.reviewWarningApproachFromBoardStepNotLine,
  _ => code,
};

String _cm(double m) => '${(m.abs() * 100).round()} cm';

/// Approach-speed caption: how many of the last three strides were measured.
String _approachNote(AppLocalizations l10n, List<double> strides) {
  final n = strides.where((v) => v > 0).length;
  if (n == 0) return l10n.reviewCannotMeasure;
  return n >= 3 ? l10n.reviewLastThreeAverage : l10n.reviewLastStepsAverage(n);
}

String _s(double? v) => v == null ? '—' : v.toStringAsFixed(2);

// ── Card ─────────────────────────────────────────────────────

class LongJumpResultCard extends ConsumerStatefulWidget {
  final String runSessionId;
  final bool showDiagram;

  const LongJumpResultCard({super.key, required this.runSessionId, this.showDiagram = true});

  @override
  ConsumerState<LongJumpResultCard> createState() => _LongJumpResultCardState();
}

class _LongJumpResultCardState extends ConsumerState<LongJumpResultCard> {
  bool _showIssues = false;

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(longJumpResultProvider(widget.runSessionId)).value;
    if (result == null) return const SizedBox.shrink();
    final issues = result.warnings.where((w) => w != 'no_takeoff_run_through').toList();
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
      onToggleIssues: issues.isEmpty ? null : () => setState(() => _showIssues = !_showIssues),
      showDiagram: widget.showDiagram,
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

  /// False when the page shows the diagram next to the video instead (LongJumpDiagramCard).
  final bool showDiagram;

  const LongJumpResultView({
    super.key,
    required this.result,
    this.imageUrl,
    this.takeoffImageUrl,
    this.showIssues = false,
    this.onToggleIssues,
    this.showDiagram = true,
  });

  @override
  Widget build(BuildContext context) {
    final issues = result.warnings.where((w) => w != 'no_takeoff_run_through').toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              result: result,
              issueCount: issues.length,
              onTap: onToggleIssues,
              expanded: showIssues,
            ),
            if (showIssues && issues.isNotEmpty) _IssueList(issues: issues),
            const SizedBox(height: 14),
            if (result.jumped)
              _JumpView(
                result: result,
                imageUrl: imageUrl,
                takeoffImageUrl: takeoffImageUrl,
                showDiagram: showDiagram,
              )
            else if (result.failure != null)
              _FailureView(
                failure: result.failure!,
                imageUrl: imageUrl,
                showDiagram: showDiagram,
                mirror: result.runDirection == 'left',
              )
            else
              Text(context.l10n.reviewTrackingUnavailable, style: TextStyle(color: _ink2)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final LongJumpResult result;
  final int issueCount;
  final VoidCallback? onTap;
  final bool expanded;

  const _Header({
    required this.result,
    required this.issueCount,
    this.onTap,
    required this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    final behind = result.takeoffBehindLineM;
    // without a detected board the line position is only estimated from the pit calibration
    final suspected = result.isJump && result.takeoff == null && behind != null && behind < 0;
    final (label, icon, color) = switch (result.status) {
      'foul' => (context.l10n.reviewFoulOverLine, Icons.flag, _bad),
      'jump' when suspected => (context.l10n.reviewPossibleFoul, Icons.flag_outlined, _warn),
      'jump' when result.takeoff == null => (
        context.l10n.reviewLineNotJudged,
        Icons.check_circle_outline,
        _ink2,
      ),
      'jump' => (context.l10n.reviewValidJump, Icons.check_circle, _good),
      'no_takeoff' => (context.l10n.reviewNoTakeoff, Icons.do_not_disturb_on, _warn),
      'tracking_lost' => (context.l10n.reviewCannotAnalyze, Icons.help, _muted),
      _ => (context.l10n.analysisFailedTitle, Icons.error, _muted),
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
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink),
            ),
            _Pill(label: label, icon: icon, color: color, filled: true),
          ],
        ),
        if (issueCount == 0)
          _Pill(label: context.l10n.reviewGoodData, icon: Icons.verified, color: _good)
        else
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: _Pill(
              label: context.l10n.reviewIssues(issueCount),
              icon: expanded ? Icons.expand_less : Icons.expand_more,
              color: _warn,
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

// ── Valid jump ───────────────────────────────────────────────

class _JumpView extends StatelessWidget {
  final LongJumpResult result;
  final String? imageUrl;
  final String? takeoffImageUrl;
  final bool showDiagram;

  const _JumpView({
    required this.result,
    this.imageUrl,
    this.takeoffImageUrl,
    this.showDiagram = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = result;
    final behind = r.takeoffBehindLineM;
    final strides = r.approach?.strideLengthsM ?? const <double>[];
    final runUpNotMeasured = r.approach?.notMeasured ?? false;
    final verdict = <String>[
      if (behind != null)
        behind < 0
            ? context.l10n.reviewToePastDistance(_cm(behind))
            : behind <= 0.10
            ? context.l10n.reviewAccurateTakeoff(_cm(behind))
            : context.l10n.reviewTakeoffBehind(_cm(behind)),
      if (r.flightTimeS != null) context.l10n.reviewFlightSeconds(_s(r.flightTimeS)),
      if (r.takeoff == null) context.l10n.reviewBoardNotFound,
    ].join('　·　');
    final landingMethod = switch (r.landingSource) {
      'segmentation' => context.l10n.reviewPersonSegmentation,
      'heel' => context.l10n.reviewKeypointEstimate,
      _ => null,
    };
    final contactTrial = r.contactPartTrial;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (r.isFoul) ...[
          _FoulBanner(result: r),
          if (takeoffImageUrl != null) ...[
            const SizedBox(height: 12),
            _Evidence(
              title: context.l10n.reviewTakeoffEvidence,
              caption: r.takeoff?.partialBoard ?? false
                  ? context.l10n.reviewFoulPartialCaption
                  : context.l10n.reviewFoulCaption,
              imageUrl: takeoffImageUrl!,
            ),
          ],
        ] else
          _Hero(
            label: context.l10n.reviewOfficialResult,
            value: r.officialM == null ? '—' : r.officialM!.toStringAsFixed(2),
            unit: r.officialM == null ? '' : 'm',
            caption: verdict,
            color: _ink,
          ),
        if (contactTrial != null) ...[
          const SizedBox(height: 12),
          _LandingContactTrialSummary(trial: contactTrial),
        ],
        if (showDiagram) ...[const SizedBox(height: 14), _JumpDiagram.forJump(r)],
        const SizedBox(height: 14),
        _KpiGrid(
          tiles: [
            if (r.isFoul) ...[
              _Kpi(
                label: context.l10n.reviewOverLine,
                value: behind == null || behind >= 0 ? '—' : '${(behind.abs() * 100).round()}',
                unit: 'cm',
                note: context.l10n.reviewToeCrossedLine,
                color: _bad,
              ),
            ],
            _Kpi(
              label: context.l10n.reviewFlightTime,
              value: _s(r.flightTimeS),
              unit: 's',
              note: context.l10n.reviewToeOffToSand,
            ),
            _Kpi(
              label: context.l10n.reviewBoardContactTime,
              value: _s(r.contactTimeS),
              unit: 's',
              note: context.l10n.reviewTouchdownToToeOff,
            ),
            if (!runUpNotMeasured)
              _Kpi(
                label: context.l10n.reviewApproachSpeed,
                value: _s(r.approach?.speedMps),
                unit: 'm/s',
                note: _approachNote(context.l10n, strides),
              ),
            if (!r.isFoul) ...[
              if (behind != null && behind < 0)
                _Kpi(
                  label: context.l10n.reviewOverLineShort,
                  value: '${(behind.abs() * 100).round()}',
                  unit: 'cm',
                  note: context.l10n.reviewSuspectedFoul,
                  color: _warn,
                )
              else
                _Kpi(
                  label: context.l10n.reviewBoardLoss,
                  value: behind == null ? '—' : '${(behind * 100).round()}',
                  unit: 'cm',
                  note: context.l10n.reviewPointToLine,
                  onTap: behind == null || r.officialM == null
                      ? null
                      : () => showBoardLossDetail(context, r, takeoffImageUrl: takeoffImageUrl),
                ),
            ],
          ],
        ),
        if (runUpNotMeasured) const _RunUpNotMeasured(),
        if (strides.any((v) => v > 0)) ...[
          const SizedBox(height: 14),
          _StrideRhythm(strides: strides),
        ],
        // both phases must be real durations for a to-scale bar
        if (r.contactTimeS != null &&
            r.flightTimeS != null &&
            r.contactTimeS! >= 0 &&
            r.flightTimeS! > 0) ...[
          const SizedBox(height: 14),
          _PhaseBar(
            contactS: r.contactTimeS!,
            flightS: r.flightTimeS!,
            td: r.boardContact,
            to: r.toeOff,
            landing: r.sandLanding,
          ),
        ],
        if (imageUrl != null && r.officialM != null)
          _Details(
            images: [
              if (!r.isFoul && takeoffImageUrl != null)
                (
                  context.l10n.reviewTakeoffImage,
                  r.takeoff?.partialBoard ?? false
                      ? context.l10n.reviewPartialCaption
                      : context.l10n.reviewBoardCaption,
                  takeoffImageUrl!,
                ),
              (context.l10n.reviewLandingImage, context.l10n.reviewLandingCaption, imageUrl!),
            ],
            rows: [
              (
                context.l10n.reviewActualFromToe,
                r.actualM == null ? '—' : '${r.actualM!.toStringAsFixed(2)} m',
              ),
              (
                context.l10n.reviewOfficialFromLine,
                r.officialM == null ? '—' : '${r.officialM!.toStringAsFixed(2)} m',
              ),
              if (r.actualSource != null)
                (
                  context.l10n.reviewToeReference,
                  r.actualSource == 'pit_homography'
                      ? context.l10n.reviewPitScaleNoBoard
                      : context.l10n.reviewBoardScale,
                ),
              (
                context.l10n.reviewDistanceIntoPit,
                r.landingIntoPitM == null ? '—' : '${r.landingIntoPitM!.toStringAsFixed(2)} m',
              ),
              (
                context.l10n.reviewBoardToPit,
                r.boardOffsetM == null ? '—' : '${r.boardOffsetM!.toStringAsFixed(2)} m',
              ),
              if (r.takeoff?.toeToLineM != null && !r.takeoff!.partialBoard)
                (
                  context.l10n.reviewToeDistanceBoard,
                  _signedCm(context.l10n, r.takeoff!.toeToLineM!),
                ),
              if (r.takeoff?.toeToLineMPit != null)
                (
                  context.l10n.reviewToeDistancePit,
                  _signedCm(context.l10n, r.takeoff!.toeToLineMPit!),
                ),
              if (r.takeoff?.partialBoard ?? false)
                (context.l10n.reviewLineReference, context.l10n.reviewVisibleBoardStrip),
              if (r.takeoff?.boardLineToPitEdgeM != null)
                (
                  context.l10n.reviewDetectedBoardToPit,
                  '${r.takeoff!.boardLineToPitEdgeM!.toStringAsFixed(2)} m',
                ),
              if (landingMethod != null) (context.l10n.reviewLandingReference, landingMethod),
            ],
          ),
      ],
    );
  }
}

class _LandingContactTrialSummary extends StatelessWidget {
  final LandingContactTrial trial;

  const _LandingContactTrialSummary({required this.trial});

  @override
  Widget build(BuildContext context) {
    final part = switch (trial.bodyPart) {
      'foot' => context.l10n.reviewContactFoot,
      'buttocks' => context.l10n.reviewContactButtocks,
      'hand' => context.l10n.reviewContactHand,
      'knee' => context.l10n.reviewContactKnee,
      'elbow' => context.l10n.reviewContactElbow,
      'shoulder' => context.l10n.reviewContactShoulder,
      _ => context.l10n.reviewContactUnknown,
    };
    final shownPart = trial.evidence == 'tracked_contact'
        ? context.l10n.reviewEstimatedPart(part)
        : part;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(10)),
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        children: [
          Text(
            context.l10n.reviewLandingBodyPart,
            style: TextStyle(fontWeight: FontWeight.w700, color: _ink2),
          ),
          Text(shownPart, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

String _signedCm(AppLocalizations l10n, double m) =>
    m < 0 ? l10n.reviewPastBy(_cm(m)) : l10n.reviewBehindBy(_cm(m));

/// A foul: the measured distance stays the headline, flagged by the red judge's flag and how far past the line.
class _FoulBanner extends StatelessWidget {
  final LongJumpResult result;

  const _FoulBanner({required this.result});

  @override
  Widget build(BuildContext context) {
    final over = result.takeoffBehindLineM;
    final cm = over == null || over >= 0 ? null : (over.abs() * 100).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 40,
            height: 52,
            child: CustomPaint(painter: _JudgeFlagPainter(color: _bad)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.reviewDistanceFromLine,
                  style: TextStyle(fontSize: 12, color: _ink2, letterSpacing: 0.5),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          result.headlineM == null ? '—' : result.headlineM!.toStringAsFixed(2),
                          style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                            height: 1.1,
                            fontFeatures: _tabular,
                          ),
                        ),
                        if (result.headlineM != null) ...[
                          const SizedBox(width: 6),
                          const Text(
                            'm',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: _ink2,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: _bad,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        context.l10n.reviewFoulBoard,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  cm == null
                      ? context.l10n.reviewFootCrossedLine
                      : context.l10n.reviewToeCrossedBy(cm.toString()),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _bad),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (result.actualM != null)
                      context.l10n.reviewActualDistanceLabel(result.actualM!.toStringAsFixed(2)),
                    context.l10n.reviewFoulNoResult,
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12, color: _ink2),
                ),
                if (result.takeoff?.uncertain ?? false) ...[
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.reviewNearLineCaution,
                    style: TextStyle(fontSize: 12, color: _warn, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A judge's flag on its pole: red = foul, white = valid.
class _JudgeFlagPainter extends CustomPainter {
  final Color color;

  const _JudgeFlagPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final pole = Paint()
      ..color = const Color(0xFF6B7280)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(6, 2), Offset(6, size.height - 2), pole);
    final w = size.width - 8;
    final flag = Path()
      ..moveTo(7, 4)
      ..cubicTo(7 + w * 0.35, 0, 7 + w * 0.65, 10, 7 + w, 5)
      ..lineTo(7 + w, 5 + size.height * 0.42)
      ..cubicTo(
        7 + w * 0.65,
        10 + size.height * 0.42,
        7 + w * 0.35,
        size.height * 0.42,
        7,
        4 + size.height * 0.44,
      )
      ..close();
    canvas.drawPath(flag, Paint()..color = color);
    canvas.drawPath(
      flag,
      Paint()
        ..color = Colors.black.withAlpha(40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _JudgeFlagPainter old) => old.color != color;
}

/// A titled check image shown open (not collapsed): the evidence of a verdict.
class _Evidence extends StatelessWidget {
  final String title;
  final String caption;
  final String imageUrl;

  const _Evidence({required this.title, required this.caption, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Container(
              height: 60,
              alignment: Alignment.center,
              color: _tile,
              child: Text(
                context.l10n.reviewImageFailed,
                style: TextStyle(fontSize: 12, color: _muted),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(caption, style: const TextStyle(fontSize: 11, color: _muted, height: 1.4)),
      ],
    );
  }
}

// ── Failed attempt ───────────────────────────────────────────

class _FailureView extends StatelessWidget {
  final LongJumpFailure failure;
  final String? imageUrl;
  final bool showDiagram;
  final bool mirror;

  const _FailureView({
    required this.failure,
    this.imageUrl,
    this.showDiagram = true,
    this.mirror = false,
  });

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final last = f.lastContactBeforeLine;
    final metres = last?.inMetres ?? false;
    String dist(LongJumpContact c) =>
        c.inMetres ? '${c.distance.toStringAsFixed(2)} m' : '${c.distance.toStringAsFixed(0)} px';
    final caption = last != null
        ? context.l10n.reviewNoTakeoffLastStep(dist(last))
        : context.l10n.reviewNoTakeoffAirborne(_s(f.longestAirborneS));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(
          label: context.l10n.reviewAttemptResult,
          value: context.l10n.reviewNoTakeoff,
          unit: '',
          caption: caption,
          color: _warn,
        ),
        if (showDiagram && f.contacts.isNotEmpty) ...[
          const SizedBox(height: 14),
          _JumpDiagram.forFailure(f, mirror: mirror),
        ],
        const SizedBox(height: 14),
        _KpiGrid(
          tiles: [
            _Kpi(
              label: context.l10n.reviewLongestAirborne,
              value: _s(f.longestAirborneS),
              unit: 's',
              note: context.l10n.reviewAirborneRequired(_s(f.requiredAirborneS)),
              color: _warn,
            ),
            _Kpi(
              label: context.l10n.reviewFinalStepClearance,
              value: last == null ? '—' : last.distance.toStringAsFixed(metres ? 2 : 0),
              unit: metres ? 'm' : 'px',
              note: context.l10n.reviewFinalContactBeforeLine,
            ),
            _Kpi(
              label: context.l10n.reviewPastLine,
              value: f.contactsPastLine?.toString() ?? '—',
              unit: context.l10n.reviewStepUnit,
              note: context.l10n.reviewContinuedIntoPit,
            ),
            if (!f.runUpNotMeasured)
              _Kpi(
                label: context.l10n.reviewApproachSpeed,
                value: _s(f.approachSpeedMps),
                unit: 'm/s',
                note: context.l10n.reviewApproachBeforeLine,
              ),
          ],
        ),
        if (f.runUpNotMeasured) const _RunUpNotMeasured(),
        if (f.approachStrideLengthsM.any((v) => v > 0)) ...[
          const SizedBox(height: 14),
          _StrideRhythm(strides: f.approachStrideLengthsM, judge: false),
        ],
        if (f.takeoffLineSource == null) ...[
          const SizedBox(height: 10),
          Text(context.l10n.reviewNoPitOrBoard, style: TextStyle(fontSize: 12, color: _ink2)),
        ],
        if (imageUrl != null && f.lineCrossing != null && f.takeoffLineSource == 'pit_calibration')
          _Details(
            images: [
              (
                context.l10n.reviewLineCrossingImage,
                context.l10n.reviewLineCrossingCaption,
                imageUrl!,
              ),
            ],
            rows: [
              (
                context.l10n.reviewCrossedLine,
                context.l10n.reviewTimeAndFrame(
                  f.lineCrossing!.timeS.toStringAsFixed(2),
                  f.lineCrossing!.frame,
                ),
              ),
              if (last != null)
                (
                  context.l10n.reviewLastStepBeforeLine,
                  context.l10n.reviewTimeAndFrame(last.timeS.toStringAsFixed(2), last.frame),
                ),
            ],
          ),
      ],
    );
  }
}

// ── Building blocks ──────────────────────────────────────────

/// Why a single-camera jump shows no approach speed or strides.
class _RunUpNotMeasured extends StatelessWidget {
  const _RunUpNotMeasured();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(context.l10n.reviewRunUpNotMeasured, style: TextStyle(fontSize: 12, color: _ink2)),
  );
}

class _Hero extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final String caption;
  final Color color;

  const _Hero({
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: _ink2, letterSpacing: 0.5)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.1,
                fontFeatures: _tabular,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                unit,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: _ink2),
              ),
            ],
          ],
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(caption, style: const TextStyle(fontSize: 13, color: _ink2, height: 1.4)),
        ],
      ],
    );
  }
}

class _Kpi {
  final String label;
  final String value;
  final String unit;
  final String note;
  final Color color;

  /// Tapping the tile opens its detail (null: not tappable).
  final VoidCallback? onTap;

  const _Kpi({
    required this.label,
    required this.value,
    required this.unit,
    required this.note,
    this.color = _ink,
    this.onTap,
  });
}

class _KpiGrid extends StatelessWidget {
  final List<_Kpi> tiles;

  const _KpiGrid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final columns = constraints.maxWidth >= 520 ? tiles.length : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: width,
                child: _KpiTile(tile: tile),
              ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  final _Kpi tile;

  const _KpiTile({required this.tile});

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _tile,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(tile.label, style: const TextStyle(fontSize: 12, color: _ink2)),
              ),
              if (tile.onTap != null) const Icon(Icons.chevron_right, size: 16, color: _muted),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                tile.value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: tile.color,
                  fontFeatures: _tabular,
                ),
              ),
              const SizedBox(width: 3),
              Text(tile.unit, style: const TextStyle(fontSize: 12, color: _ink2)),
            ],
          ),
          Text(tile.note, style: const TextStyle(fontSize: 11, color: _muted)),
        ],
      ),
    );
    if (tile.onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(12), onTap: tile.onTap, child: box),
    );
  }
}

/// Last strides before the board, with the classic rhythm check (penultimate long, last short).
class _StrideRhythm extends StatelessWidget {
  final List<double> strides;
  final bool judge;

  const _StrideRhythm({required this.strides, this.judge = true});

  @override
  Widget build(BuildContext context) {
    final n = strides.length;
    final labels = [
      for (var i = 0; i < n; i++)
        i == n - 1
            ? context.l10n.reviewLastStride
            : context.l10n.reviewNthLastStep(math.min(n - i, 6).toString()),
    ];
    final maxStride = math.max(strides.reduce(math.max), 1e-6);
    final rhythm = judge && n >= 2 && strides[n - 2] > strides[n - 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.reviewLastStrides,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink),
            ),
            if (judge && n >= 2) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  rhythm
                      ? context.l10n.reviewTypicalRhythm
                      : context.l10n.reviewFinalStepNotShorter,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11, color: rhythm ? _good : _ink2),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${strides[i].toStringAsFixed(2)} m',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                        fontFeatures: _tabular,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      height: 42 * strides[i] / maxStride,
                      decoration: BoxDecoration(
                        color: i == n - 1 ? const Color(0xFF64748B) : const Color(0xFFCBD5E1),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Board contact and flight drawn to scale on one bar.
class _PhaseBar extends StatelessWidget {
  final double contactS;
  final double flightS;
  final LongJumpEvent? td;
  final LongJumpEvent? to;
  final LongJumpEvent? landing;

  const _PhaseBar({required this.contactS, required this.flightS, this.td, this.to, this.landing});

  @override
  Widget build(BuildContext context) {
    final total = contactS + flightS;
    final contactFlex = math.max(1, (contactS / total * 1000).round());
    final flightFlex = math.max(1, (flightS / total * 1000).round());
    String t(LongJumpEvent? e) => e == null ? '' : '${e.timeS.toStringAsFixed(2)} s';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.reviewTakeoffPhases,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 28,
            child: Row(
              children: [
                Expanded(
                  flex: contactFlex,
                  child: Container(
                    color: const Color(0xFF475569),
                    alignment: Alignment.center,
                    child: contactS / total > 0.12
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.l10n.reviewPhaseContact(contactS.toStringAsFixed(2)),
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
                Container(width: 2, color: Colors.white),
                Expanded(
                  flex: flightFlex,
                  child: Container(
                    color: const Color(0xFFDBEAFE),
                    alignment: Alignment.center,
                    child: Text(
                      context.l10n.reviewPhaseFlight(flightS.toStringAsFixed(2)),
                      style: const TextStyle(
                        fontSize: 11,
                        color: _landing,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            const style = TextStyle(fontSize: 11, color: _muted);
            final boundary = constraints.maxWidth * contactS / total;
            return SizedBox(
              height: 16,
              child: Stack(
                children: [
                  Positioned(left: 0, child: Text(context.l10n.reviewPhaseTd(t(td)), style: style)),
                  Positioned(
                    left: math.max(boundary - 4, 78),
                    child: Text(context.l10n.reviewPhaseTo(t(to)), style: style),
                  ),
                  Positioned(
                    right: 0,
                    child: Text(context.l10n.reviewPhaseLanding(t(landing)), style: style),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  final List<(String title, String caption, String url)> images;
  final List<(String, String)> rows;

  const _Details({required this.images, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 4),
          title: Text(
            context.l10n.reviewDetailsAndImages,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink),
          ),
          children: [
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(label, style: const TextStyle(fontSize: 12, color: _ink2)),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 12, color: _ink, fontFeatures: _tabular),
                      ),
                    ),
                  ],
                ),
              ),
            for (final (title, caption, url) in images) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$title · $caption',
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Jump diagram ─────────────────────────────────────────────

/// Side view of runway, board and pit to scale (metres from the take-off line): approach footprints,
/// take-off point, flight arc and landing with the measured distance -- or, for a failed attempt, the
/// footprints running past the line.
class _JumpDiagram extends StatelessWidget {
  final List<double> approach;
  final List<double> strides;
  final double? takeoffX;
  final double? landingX;
  final double boardOffsetM;
  final List<double> failedMarks;
  final bool mirror;

  /// Foul: take-off past the line, distance only for reference.
  final bool foul;

  const _JumpDiagram({
    required this.approach,
    required this.strides,
    required this.takeoffX,
    required this.landingX,
    required this.boardOffsetM,
    required this.failedMarks,
    this.mirror = false,
    this.foul = false,
  });

  factory _JumpDiagram.forJump(LongJumpResult r) {
    final behind = r.takeoffBehindLineM;
    return _JumpDiagram(
      approach: r.approach?.contacts.map((c) => c.fromLineM).toList() ?? const [],
      strides: r.approach?.strideLengthsM ?? const [],
      takeoffX: behind == null ? null : -behind,
      landingX: r.officialM,
      boardOffsetM: r.boardOffsetM ?? 2.0,
      failedMarks: const [],
      mirror: r.runDirection == 'left',
      foul: r.isFoul,
    );
  }

  factory _JumpDiagram.forFailure(LongJumpFailure f, {bool mirror = false}) => _JumpDiagram(
    approach: const [],
    strides: const [],
    takeoffX: null,
    landingX: null,
    boardOffsetM: 2.0,
    failedMarks: f.contacts.map((c) => c.fromLineM).toList(),
    mirror: mirror,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: _tile,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: CustomPaint(
        painter: _JumpDiagramPainter(
          l10n: context.l10n,
          approach: approach,
          strides: strides,
          takeoffX: takeoffX,
          landingX: landingX,
          boardOffsetM: boardOffsetM,
          failedMarks: failedMarks,
          mirror: mirror,
          foul: foul,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _JumpDiagramPainter extends CustomPainter {
  final AppLocalizations l10n;
  final List<double> approach;
  final List<double> strides;
  final double? takeoffX;
  final double? landingX;
  final double boardOffsetM;
  final List<double> failedMarks;
  final bool mirror;
  final bool foul;

  _JumpDiagramPainter({
    required this.l10n,
    required this.approach,
    required this.strides,
    required this.takeoffX,
    required this.landingX,
    required this.boardOffsetM,
    required this.failedMarks,
    this.mirror = false,
    this.foul = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final marks = [
      ...approach,
      ...failedMarks,
      if (takeoffX != null) takeoffX!,
      if (landingX != null) landingX!,
    ];
    final xMin = math
        .min(-4.0, (marks.isEmpty ? -4.0 : marks.reduce(math.min)) - 0.6)
        .floorToDouble();
    final xMax = math
        .max(boardOffsetM + 3.0, (marks.isEmpty ? 4.0 : marks.reduce(math.max)) + 0.8)
        .ceilToDouble();
    const padX = 14.0;
    final scale = (size.width - 2 * padX) / (xMax - xMin);
    // mirror: draw the run toward the left, like the athlete in the pit camera video
    double px(double x) =>
        mirror ? size.width - padX - (x - xMin) * scale : padX + (x - xMin) * scale;
    final groundTop = size.height * 0.62;
    const band = 14.0;
    final bandMid = groundTop + band / 2;

    // ground: runway then pit
    Rect span(double a, double b) =>
        Rect.fromLTRB(math.min(px(a), px(b)), groundTop, math.max(px(a), px(b)), groundTop + band);
    canvas.drawRRect(
      RRect.fromRectAndRadius(span(xMin, boardOffsetM), const Radius.circular(3)),
      Paint()..color = _runway,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(span(boardOffsetM, xMax), const Radius.circular(3)),
      Paint()..color = _sand,
    );
    final firstMark = marks.isEmpty ? xMax : marks.reduce(math.min);
    if (firstMark - xMin > 1.6) {
      _inward(
        canvas,
        l10n.reviewRunway,
        px(xMin),
        groundTop + 1.5,
        9.5,
        const Color(0xFF7C2D12),
        fromLeft: !mirror,
        bold: true,
      );
    }
    _inward(
      canvas,
      l10n.reviewSandpit,
      px(xMax),
      groundTop - 14,
      9.5,
      const Color(0xFF92400E),
      fromLeft: mirror,
      bold: true,
    );

    // board and take-off line
    canvas.drawRect(
      Rect.fromLTRB(
        math.min(px(-0.2), px(0)),
        groundTop + 1,
        math.max(px(-0.2), px(0)),
        groundTop + band - 1,
      ),
      Paint()..color = Colors.white,
    );
    final failed = failedMarks.isNotEmpty;
    final lineColor = failed || foul ? _bad : _ink;
    canvas.drawLine(
      Offset(px(0), groundTop - 4),
      Offset(px(0), groundTop + band + 2),
      Paint()
        ..color = lineColor
        ..strokeWidth = 2,
    );
    final dimY = 20.0;
    _dashed(
      canvas,
      Path()
        ..moveTo(px(0), dimY)
        ..lineTo(px(0), groundTop - 4),
      Paint()
        ..color = lineColor.withAlpha(110)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
    if (failed || landingX == null) {
      _text(
        canvas,
        l10n.reviewTakeoffLine,
        Offset(px(0), dimY - 16),
        10.5,
        lineColor,
        center: true,
        bold: true,
      );
    }

    // metre ticks
    for (var x = xMin; x <= xMax + 1e-6; x += 1) {
      final tickX = px(x);
      canvas.drawLine(
        Offset(tickX, groundTop + band),
        Offset(tickX, groundTop + band + 4),
        Paint()..color = _muted,
      );
      final last = x + 1 > xMax + 1e-6;
      if (last || x.round() % (scale < 28 ? 2 : 1) == 0) {
        final label = last ? '${x.toStringAsFixed(0)} m' : x.toStringAsFixed(0);
        final shift = last ? (mirror ? 8.0 : -8.0) : 0.0;
        _text(
          canvas,
          label,
          Offset(tickX + shift, groundTop + band + 5),
          9.5,
          _muted,
          center: true,
        );
      }
    }

    // approach footprints with stride labels
    final dot = Paint()..color = const Color(0xFF64748B);
    for (var i = 0; i < approach.length; i++) {
      canvas.drawCircle(Offset(px(approach[i]), bandMid), 4.2, dot);
      if (i > 0 && i - 1 < strides.length) {
        final mid = (px(approach[i - 1]) + px(approach[i])) / 2;
        _text(
          canvas,
          strides[i - 1].toStringAsFixed(2),
          Offset(mid, groundTop - 14),
          9.5,
          _ink2,
          center: true,
        );
      }
    }

    // failed attempt: contacts before the line grey, past the line red
    for (final x in failedMarks) {
      canvas.drawCircle(
        Offset(px(x), bandMid),
        4.2,
        Paint()..color = x > 0 ? _bad : const Color(0xFF64748B),
      );
    }
    if (failedMarks.any((x) => x > 0)) {
      final firstPast = failedMarks.where((x) => x > 0).reduce(math.min);
      _inward(
        canvas,
        mirror ? '← ${l10n.reviewPassedWithoutJump}' : '${l10n.reviewPassedWithoutJump} →',
        px(math.max(0.3, firstPast)),
        groundTop - 26,
        11,
        _bad,
        fromLeft: !mirror,
        bold: true,
      );
    }

    // flight arc, take-off and landing
    if (takeoffX != null && landingX != null) {
      final start = Offset(px(takeoffX!), groundTop);
      final end = Offset(px(landingX!), groundTop);
      final peakY = dimY + 22;
      final control = Offset((start.dx + end.dx) / 2, 2 * peakY - groundTop);
      final arc = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
      _dashed(
        canvas,
        arc,
        Paint()
          ..color = _landing.withAlpha(150)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(start, 5.5, Paint()..color = foul ? _bad : _good);
      canvas.drawCircle(
        start,
        5.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(end, 6, Paint()..color = _landing);
      canvas.drawCircle(
        end,
        6,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _text(
        canvas,
        l10n.reviewTakeoff,
        Offset(start.dx, groundTop + band + 18),
        10,
        foul ? _bad : _good,
        center: true,
        bold: true,
      );
      _text(
        canvas,
        l10n.reviewLanding,
        Offset(end.dx, groundTop + band + 18),
        10,
        _landing,
        center: true,
        bold: true,
      );
      if (foul && takeoffX! > 0) {
        _text(
          canvas,
          l10n.reviewDiagramOverLine((takeoffX! * 100).round().toString()),
          Offset(start.dx, groundTop - 30),
          10.5,
          _bad,
          center: true,
          bold: true,
        );
      }

      // measured distance: take-off line -> landing
      final dim = Paint()
        ..color = _ink
        ..strokeWidth = 1.2;
      final from = px(0); // measured from the take-off line, also for a foul
      canvas.drawLine(Offset(from, dimY), Offset(end.dx, dimY), dim);
      canvas.drawLine(Offset(from, dimY - 5), Offset(from, dimY + 5), dim);
      canvas.drawLine(Offset(end.dx, dimY - 5), Offset(end.dx, dimY + 5), dim);
      final label = foul
          ? l10n.reviewLineToLandingFoul(landingX!.toStringAsFixed(2))
          : l10n.reviewLineToLanding(landingX!.toStringAsFixed(2));
      final painter = _layout(label, 12, foul ? _bad : _ink, bold: true);
      final labelCenter = Offset((from + end.dx) / 2, dimY);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: labelCenter,
            width: painter.width + 12,
            height: painter.height + 4,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = Colors.white,
      );
      painter.paint(canvas, labelCenter - Offset(painter.width / 2, painter.height / 2));
    }
  }

  TextPainter _layout(String text, double size, Color color, {bool bold = false}) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at,
    double size,
    Color color, {
    bool center = false,
    bool bold = false,
  }) {
    final painter = _layout(text, size, color, bold: bold);
    painter.paint(canvas, center ? at - Offset(painter.width / 2, 0) : at);
  }

  /// Text starting at [x] and running inward (to the right when [fromLeft], else ending at [x]).
  void _inward(
    Canvas canvas,
    String text,
    double x,
    double y,
    double size,
    Color color, {
    required bool fromLeft,
    bool bold = false,
  }) {
    final painter = _layout(text, size, color, bold: bold);
    painter.paint(canvas, Offset(fromLeft ? x + 6 : x - 6 - painter.width, y));
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, math.min(distance + 6, metric.length)), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _JumpDiagramPainter old) =>
      old.l10n != l10n ||
      old.approach != approach ||
      old.takeoffX != takeoffX ||
      old.landingX != landingX ||
      old.failedMarks != failedMarks ||
      old.mirror != mirror ||
      old.foul != foul;
}

// ── Left-column pieces (next to the video) ───────────────────

/// Card around the jump diagram, drawn in the same direction as the pit camera video.
class LongJumpDiagramCard extends ConsumerWidget {
  final String runSessionId;

  const LongJumpDiagramCard({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(longJumpResultProvider(runSessionId)).value;
    if (r == null) return const SizedBox.shrink();
    final Widget? diagram = r.jumped && r.officialM != null
        ? _JumpDiagram.forJump(r)
        : (r.failure != null && r.failure!.contacts.isNotEmpty
              ? _JumpDiagram.forFailure(r.failure!, mirror: r.runDirection == 'left')
              : null);
    if (diagram == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                context.l10n.reviewJumpDiagram,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink),
              ),
              const Spacer(),
              Text(
                context.l10n.reviewDiagramSubtitle,
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          diagram,
        ],
      ),
    );
  }
}

/// Buttons that jump the pit camera video to the take-off / landing frames.
class LongJumpEventBar extends ConsumerWidget {
  final String runSessionId;

  const LongJumpEventBar({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(longJumpResultProvider(runSessionId)).value;
    final times = r?.videoTimes;
    if (r == null || times == null || !r.jumped) return const SizedBox.shrink();
    final controller = ref.watch(trialVideoControllerProvider(runSessionId)).value;

    Widget chip(String label, String sub, double? seconds, Color color, IconData icon) {
      final enabled = seconds != null && controller != null;
      return Expanded(
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enabled
                ? () => controller.seekTo(
                    times.cameraIndex,
                    Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round()),
                  )
                : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _line),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: enabled ? color : _muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        Text(
                          sub,
                          style: const TextStyle(
                            fontSize: 11,
                            color: _muted,
                            fontFeatures: _tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    String at(LongJumpEvent? e) => e == null ? '—' : '${e.timeS.toStringAsFixed(2)} s';
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          chip(
            r.isFoul ? context.l10n.reviewFoulTouchdown : context.l10n.reviewTouchdownEvent,
            r.isFoul && (r.takeoffBehindLineM ?? 0) < 0
                ? '${at(r.boardContact)} · ${_signedCm(context.l10n, r.takeoffBehindLineM!)}'
                : at(r.boardContact),
            times.boardContactS,
            r.isFoul ? _bad : const Color(0xFF475569),
            r.isFoul ? Icons.flag : Icons.directions_run,
          ),
          const SizedBox(width: 8),
          chip(
            context.l10n.reviewToeOffEvent,
            at(r.toeOff),
            times.toeOffS,
            _good,
            Icons.flight_takeoff,
          ),
          const SizedBox(width: 8),
          chip(
            context.l10n.reviewSandContact,
            at(r.sandLanding),
            times.sandLandingS,
            _landing,
            Icons.flight_land,
          ),
        ],
      ),
    );
  }
}

// ── Board loss detail ────────────────────────────────────────

/// Opens the 踏板損失 detail: where the toe left the ground, the take-off line, and the official
/// result against the distance actually jumped from the toe.
Future<void> showBoardLossDetail(
  BuildContext context,
  LongJumpResult r, {
  String? takeoffImageUrl,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: BoardLossDetail(result: r, takeoffImageUrl: takeoffImageUrl),
        ),
      ),
    ),
  );
}

/// The board loss in numbers and a schematic: toe → take-off line (the loss) → landing.
class BoardLossDetail extends StatelessWidget {
  final LongJumpResult result;
  final String? takeoffImageUrl;

  const BoardLossDetail({super.key, required this.result, this.takeoffImageUrl});

  @override
  Widget build(BuildContext context) {
    final r = result;
    final loss = r.takeoffBehindLineM ?? 0;
    final official = r.officialM ?? 0;
    // actual_m = into the pit + board offset + toe-to-line = official + loss; fall back to that sum
    final actual = r.actualM ?? official + loss;
    final lossCm = (loss * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.reviewBoardLoss,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: context.l10n.close,
            ),
          ],
        ),
        Text(
          context.l10n.reviewBoardLossStatement(lossCm.toString()),
          style: const TextStyle(fontSize: 13, color: _ink2, height: 1.4),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 150,
          child: CustomPaint(
            painter: _BoardLossPainter(
              l10n: context.l10n,
              officialM: official,
              actualM: actual,
              lossM: loss,
            ),
            size: Size.infinite,
          ),
        ),
        Text(context.l10n.reviewLossDiagramScale, style: TextStyle(fontSize: 11, color: _muted)),
        const SizedBox(height: 12),
        _lossRow(context.l10n.reviewActualFromToe, '${actual.toStringAsFixed(2)} m', _ink2),
        _lossRow(context.l10n.reviewOfficialFromLineFull, '${official.toStringAsFixed(2)} m', _ink),
        const Divider(height: 18, color: _line),
        _lossRow(context.l10n.reviewLossDifference, '$lossCm cm', _warn, bold: true),
        if (lossCm > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              context.l10n.reviewBoardLossExample(actual.toStringAsFixed(2), lossCm.toString()),
              style: const TextStyle(fontSize: 12, color: _ink2, height: 1.4),
            ),
          ),
        if (takeoffImageUrl != null) ...[
          const SizedBox(height: 16),
          _Evidence(
            title: context.l10n.reviewTakeoffImage,
            caption: r.takeoff?.partialBoard ?? false
                ? context.l10n.reviewPartialCaption
                : context.l10n.reviewBoardEvidenceCaption,
            imageUrl: takeoffImageUrl!,
          ),
        ],
      ],
    );
  }

  static Widget _lossRow(String label, String value, Color color, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 13, color: _ink2)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 17 : 15,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: color,
            fontFeatures: _tabular,
          ),
        ),
      ],
    ),
  );
}

/// Runway → board → sand, left to right: toe dot, take-off line, landing mark, and two brackets
/// (actual from the toe above, official from the line below).  The loss segment is drawn wider than
/// its scale so a 10–20 cm gap stays visible next to a 5 m jump.
class _BoardLossPainter extends CustomPainter {
  final AppLocalizations l10n;
  final double officialM;
  final double actualM;
  final double lossM;

  _BoardLossPainter({
    required this.l10n,
    required this.officialM,
    required this.actualM,
    required this.lossM,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 12.0, right = 12.0;
    final w = size.width - left - right;
    final groundY = size.height * 0.55;
    // loss gets at least 14 % of the width; the jump fills the rest in proportion
    final lossW = lossM <= 0 ? 0.0 : math.max(w * 0.14, w * lossM / math.max(actualM, 0.01));
    final toeX = left + 6;
    final lineX = toeX + lossW;
    final landX = left + w - 10;

    // runway, board (20 cm wide, drawn at the loss segment's scale when it is short), sand
    final runway = Paint()..color = _runway;
    final sand = Paint()..color = _sand;
    final pitX = lineX + (landX - lineX) * 0.32;
    canvas.drawRect(Rect.fromLTRB(left, groundY, pitX, groundY + 14), runway);
    canvas.drawRect(Rect.fromLTRB(pitX, groundY, left + w, groundY + 14), sand);
    final boardW = lossM > 0 ? math.min(lossW * 0.20 / lossM, lossW + 6) : 10.0;
    canvas.drawRect(
      Rect.fromLTRB(lineX - boardW, groundY, lineX, groundY + 14),
      Paint()..color = Colors.white,
    );

    // loss segment
    final lossPaint = Paint()
      ..color = _warn.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTRB(toeX, groundY - 3, lineX, groundY + 17), lossPaint);

    // take-off line
    canvas.drawLine(
      Offset(lineX, groundY - 24),
      Offset(lineX, groundY + 24),
      Paint()
        ..color = _bad
        ..strokeWidth = 2,
    );
    // toe and landing
    canvas.drawCircle(Offset(toeX, groundY), 5, Paint()..color = _warn);
    canvas.drawCircle(Offset(landX, groundY + 7), 5, Paint()..color = _landing);

    _label(canvas, l10n.reviewToe, Offset(toeX, groundY + 20), _warn, align: TextAlign.left);
    _label(canvas, l10n.reviewTakeoffLine, Offset(lineX, groundY + 26), _bad);
    _label(
      canvas,
      l10n.reviewLanding,
      Offset(landX, groundY + 20),
      _landing,
      align: TextAlign.right,
    );
    _label(
      canvas,
      l10n.reviewLossDistance((lossM * 100).round().toString()),
      Offset((toeX + lineX) / 2, groundY - 22),
      _warn,
      bold: true,
    );

    // brackets: actual (toe → landing) on top, official (line → landing) below the ground
    _bracket(canvas, toeX, landX, 16, l10n.reviewLossActual(actualM.toStringAsFixed(2)), _ink2);
    _bracket(
      canvas,
      lineX,
      landX,
      groundY + 46,
      l10n.reviewLossOfficial(officialM.toStringAsFixed(2)),
      _ink,
    );
  }

  void _bracket(Canvas canvas, double a, double b, double y, String text, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(a, y), Offset(b, y), paint);
    canvas.drawLine(Offset(a, y - 5), Offset(a, y + 5), paint);
    canvas.drawLine(Offset(b, y - 5), Offset(b, y + 5), paint);
    _label(canvas, text, Offset((a + b) / 2, y + 6), color, bold: true);
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at,
    Color color, {
    TextAlign align = TextAlign.center,
    bool bold = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          fontFeatures: _tabular,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.left => at.dx - 4,
      TextAlign.right => at.dx - painter.width + 4,
      _ => at.dx - painter.width / 2,
    };
    painter.paint(canvas, Offset(dx, at.dy));
  }

  @override
  bool shouldRepaint(_BoardLossPainter old) =>
      old.l10n != l10n ||
      old.officialM != officialM ||
      old.actualM != actualM ||
      old.lossM != lossM;
}
