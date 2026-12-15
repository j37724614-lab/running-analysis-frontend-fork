import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/kpi_grid.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/result_parts.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/stride_rhythm.dart';
import 'package:frontend/utils/locale_provider.dart';

/// An attempt without a take-off, and why it failed.
class FailedAttemptView extends StatelessWidget {
  final LongJumpFailure failure;
  final String? imageUrl;

  const FailedAttemptView({super.key, required this.failure, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final last = f.lastContactBeforeLine;
    final metres = last?.inMetres ?? false;
    String dist(LongJumpContact c) =>
        c.inMetres ? '${c.distance.toStringAsFixed(2)} m' : '${c.distance.toStringAsFixed(0)} px';
    final caption = last != null
        ? context.l10n.reviewNoTakeoffLastStep(dist(last))
        : context.l10n.reviewNoTakeoffAirborne(twoDecimals(f.longestAirborneS));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultHeadline(
          label: context.l10n.reviewAttemptResult,
          value: context.l10n.reviewNoTakeoff,
          unit: '',
          caption: caption,
          color: LongJumpColors.warn,
        ),
        const SizedBox(height: 14),
        KpiGrid(
          tiles: [
            Kpi(
              label: context.l10n.reviewLongestAirborne,
              value: twoDecimals(f.longestAirborneS),
              unit: 's',
              note: context.l10n.reviewAirborneRequired(twoDecimals(f.requiredAirborneS)),
              color: LongJumpColors.warn,
            ),
            Kpi(
              label: context.l10n.reviewFinalStepClearance,
              value: last == null ? '—' : last.distance.toStringAsFixed(metres ? 2 : 0),
              unit: metres ? 'm' : 'px',
              note: context.l10n.reviewFinalContactBeforeLine,
            ),
            Kpi(
              label: context.l10n.reviewPastLine,
              value: f.contactsPastLine?.toString() ?? '—',
              unit: context.l10n.reviewStepUnit,
              note: context.l10n.reviewContinuedIntoPit,
            ),
            if (!f.runUpNotMeasured)
              Kpi(
                label: context.l10n.reviewApproachSpeed,
                value: twoDecimals(f.approachSpeedMps),
                unit: 'm/s',
                note: context.l10n.reviewApproachBeforeLine,
              ),
          ],
        ),
        if (f.runUpNotMeasured) const RunUpNotMeasured(),
        if (f.approachStrideLengthsM.any((v) => v > 0)) ...[
          const SizedBox(height: 14),
          StrideRhythm(strides: f.approachStrideLengthsM, judge: false),
        ],
        if (f.takeoffLineSource == null) ...[
          const SizedBox(height: 10),
          Text(
            context.l10n.reviewNoPitOrBoard,
            style: TextStyle(fontSize: 12, color: LongJumpColors.ink2),
          ),
        ],
        if (imageUrl != null && f.lineCrossing != null && f.takeoffLineSource == 'pit_calibration')
          ResultDetails(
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
