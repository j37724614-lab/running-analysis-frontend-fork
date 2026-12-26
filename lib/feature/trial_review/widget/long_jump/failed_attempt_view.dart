import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/result_parts.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Why an attempt without a take-off failed.
class FailedAttemptView extends StatelessWidget {
  final LongJumpFailure failure;
  final String? imageUrl;

  const FailedAttemptView({super.key, required this.failure, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final last = f.lastContactBeforeLine;
    String dist(LongJumpContact c) =>
        c.inMetres ? '${c.distance.toStringAsFixed(2)} m' : '${c.distance.toStringAsFixed(0)} px';
    final caption = last != null
        ? context.l10n.reviewNoTakeoffLastStep(dist(last))
        : context.l10n.reviewNoTakeoffAirborne(twoDecimals(f.longestAirborneS));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LongJumpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(caption, style: const TextStyle(fontSize: 13, color: LongJumpColors.ink)),
              if (f.takeoffLineSource == null) ...[
                const SizedBox(height: 6),
                Text(
                  context.l10n.reviewNoPitOrBoard,
                  style: TextStyle(fontSize: 12, color: LongJumpColors.ink2),
                ),
              ],
            ],
          ),
        ),
        if (imageUrl != null && f.lineCrossing != null && f.takeoffLineSource == 'pit_calibration')
          LongJumpCard(
            child: ResultDetails(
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
          ),
      ],
    );
  }
}
