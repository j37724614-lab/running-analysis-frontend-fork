import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/board_loss_detail.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/foul_banner.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/kpi_grid.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/phase_bar.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/result_parts.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/stride_rhythm.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';

/// A jump with its distance, valid or foul.
class MeasuredJumpView extends StatelessWidget {
  final LongJumpResult result;
  final String? imageUrl;
  final String? takeoffImageUrl;

  const MeasuredJumpView({super.key, required this.result, this.imageUrl, this.takeoffImageUrl});

  List<double> get _strides => result.approach?.strideLengthsM ?? const [];

  bool get _runUpNotMeasured => result.approach?.notMeasured ?? false;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final imageUrl = this.imageUrl;
    final contactTrial = r.contactPartTrial;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (r.isFoul) ...[
          FoulBanner(result: r),
          if (takeoffImageUrl != null) ...[
            const SizedBox(height: 12),
            EvidenceImage(
              title: context.l10n.reviewTakeoffEvidence,
              caption: r.takeoff?.partialBoard ?? false
                  ? context.l10n.reviewFoulPartialCaption
                  : context.l10n.reviewFoulCaption,
              imageUrl: takeoffImageUrl!,
            ),
          ],
        ] else
          ResultHeadline(
            label: context.l10n.reviewOfficialResult,
            value: r.officialM == null ? '—' : r.officialM!.toStringAsFixed(2),
            unit: r.officialM == null ? '' : 'm',
            caption: _verdict(context.l10n),
            color: LongJumpColors.ink,
          ),
        if (contactTrial != null) ...[
          const SizedBox(height: 12),
          _LandingContactTrialSummary(trial: contactTrial),
        ],
        const SizedBox(height: 14),
        KpiGrid(tiles: _kpis(context)),
        if (_runUpNotMeasured) const RunUpNotMeasured(),
        if (_strides.any((v) => v > 0)) ...[
          const SizedBox(height: 14),
          StrideRhythm(strides: _strides),
        ],
        // both phases must be real durations for a to-scale bar
        if (r.contactTimeS != null &&
            r.flightTimeS != null &&
            r.contactTimeS! >= 0 &&
            r.flightTimeS! > 0) ...[
          const SizedBox(height: 14),
          PhaseBar(
            contactS: r.contactTimeS!,
            flightS: r.flightTimeS!,
            td: r.boardContact,
            to: r.toeOff,
            landing: r.sandLanding,
          ),
        ],
        if (imageUrl != null && r.officialM != null)
          ResultDetails(
            images: _images(context.l10n, landingImageUrl: imageUrl),
            rows: _detailRows(context.l10n),
          ),
      ],
    );
  }

  /// The caption under the result: take-off accuracy and flight time.
  String _verdict(AppLocalizations l10n) {
    final r = result;
    final behind = r.takeoffBehindLineM;
    return <String>[
      if (behind != null)
        behind < 0
            ? l10n.reviewToePastDistance(shownCm(behind))
            : behind <= 0.10
            ? l10n.reviewAccurateTakeoff(shownCm(behind))
            : l10n.reviewTakeoffBehind(shownCm(behind)),
      if (r.flightTimeS != null) l10n.reviewFlightSeconds(twoDecimals(r.flightTimeS)),
      if (r.takeoff == null) l10n.reviewBoardNotFound,
    ].join('　·　');
  }

  List<Kpi> _kpis(BuildContext context) {
    final l10n = context.l10n;
    final r = result;
    final behind = r.takeoffBehindLineM;
    return [
      if (r.isFoul) ...[
        Kpi(
          label: l10n.reviewOverLine,
          value: behind == null || behind >= 0 ? '—' : '${(behind.abs() * 100).round()}',
          unit: 'cm',
          note: l10n.reviewToeCrossedLine,
          color: LongJumpColors.bad,
        ),
      ],
      Kpi(
        label: l10n.reviewFlightTime,
        value: twoDecimals(r.flightTimeS),
        unit: 's',
        note: l10n.reviewToeOffToSand,
      ),
      Kpi(
        label: l10n.reviewBoardContactTime,
        value: twoDecimals(r.contactTimeS),
        unit: 's',
        note: l10n.reviewTouchdownToToeOff,
      ),
      if (!_runUpNotMeasured)
        Kpi(
          label: l10n.reviewApproachSpeed,
          value: twoDecimals(r.approach?.speedMps),
          unit: 'm/s',
          note: _approachNote(l10n, _strides),
        ),
      if (!r.isFoul) ...[
        if (behind != null && behind < 0)
          Kpi(
            label: l10n.reviewOverLineShort,
            value: '${(behind.abs() * 100).round()}',
            unit: 'cm',
            note: l10n.reviewSuspectedFoul,
            color: LongJumpColors.warn,
          )
        else
          Kpi(
            label: l10n.reviewBoardLoss,
            value: behind == null ? '—' : '${(behind * 100).round()}',
            unit: 'cm',
            note: l10n.reviewPointToLine,
            onTap: behind == null || r.officialM == null
                ? null
                : () => showBoardLossDetail(context, r, takeoffImageUrl: takeoffImageUrl),
          ),
      ],
    ];
  }

  List<ResultImage> _images(AppLocalizations l10n, {required String landingImageUrl}) {
    final r = result;
    return [
      if (!r.isFoul && takeoffImageUrl != null)
        (
          l10n.reviewTakeoffImage,
          r.takeoff?.partialBoard ?? false ? l10n.reviewPartialCaption : l10n.reviewBoardCaption,
          takeoffImageUrl!,
        ),
      (l10n.reviewLandingImage, l10n.reviewLandingCaption, landingImageUrl),
    ];
  }

  List<(String, String)> _detailRows(AppLocalizations l10n) {
    final r = result;
    final landingMethod = switch (r.landingSource) {
      'segmentation' => l10n.reviewPersonSegmentation,
      'heel' => l10n.reviewKeypointEstimate,
      _ => null,
    };
    return [
      (l10n.reviewActualFromToe, shownMetres(r.actualM)),
      (l10n.reviewOfficialFromLine, shownMetres(r.officialM)),
      if (r.actualSource != null)
        (
          l10n.reviewToeReference,
          r.actualSource == 'pit_homography' ? l10n.reviewPitScaleNoBoard : l10n.reviewBoardScale,
        ),
      (l10n.reviewDistanceIntoPit, shownMetres(r.landingIntoPitM)),
      (l10n.reviewBoardToPit, shownMetres(r.boardOffsetM)),
      if (r.takeoff?.toeToLineM != null && !r.takeoff!.partialBoard)
        (l10n.reviewToeDistanceBoard, shownSignedCm(l10n, r.takeoff!.toeToLineM!)),
      if (r.takeoff?.toeToLineMPit != null)
        (l10n.reviewToeDistancePit, shownSignedCm(l10n, r.takeoff!.toeToLineMPit!)),
      if (r.takeoff?.partialBoard ?? false)
        (l10n.reviewLineReference, l10n.reviewVisibleBoardStrip),
      if (r.takeoff?.boardLineToPitEdgeM != null)
        (l10n.reviewDetectedBoardToPit, shownMetres(r.takeoff!.boardLineToPitEdgeM)),
      if (landingMethod != null) (l10n.reviewLandingReference, landingMethod),
    ];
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
      decoration: BoxDecoration(
        color: LongJumpColors.tile,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        children: [
          Text(
            context.l10n.reviewLandingBodyPart,
            style: TextStyle(fontWeight: FontWeight.w700, color: LongJumpColors.ink2),
          ),
          Text(shownPart, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Approach-speed caption: how many of the last three strides were measured.
String _approachNote(AppLocalizations l10n, List<double> strides) {
  final n = strides.where((v) => v > 0).length;
  if (n == 0) return l10n.reviewCannotMeasure;
  return n >= 3 ? l10n.reviewLastThreeAverage : l10n.reviewLastStepsAverage(n);
}
