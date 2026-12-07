import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/long_jump_result_card.dart';
import 'package:intl/intl.dart';

/// Compact "which trial am I looking at" summary shown next to the runner
/// selector: date, average step length/cadence, and (for long-jump trials)
/// the official jump distance.
class CurrentTrialSummaryHeader extends ConsumerWidget {
  final String runSessionId;

  const CurrentTrialSummaryHeader({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infoAsync = ref.watch(videoInfoProvider(runSessionId));
    final stepsAsync = ref.watch(trialReviewStepsProvider(runSessionId));

    final info = infoAsync.value;
    final steps = stepsAsync.value;
    if (info == null) return const SizedBox.shrink();

    // Prefer the new long-jump result (pit homography); fall back to the legacy
    // final_landing step for trials analysed before it existed.
    final longJump = ref.watch(longJumpResultProvider(runSessionId)).value;
    final distance = longJump?.headlineM ?? (steps == null ? null : jumpDistanceM(steps));

    final isNoTakeoff = longJump?.status == 'no_takeoff';
    final isFoul = longJump?.isFoul ?? false;
    final overLine = longJump?.takeoffBehindLineM;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${info.runnerName}　${DateFormat('yyyy/MM/dd HH:mm').format(info.date)}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF111827)),
        ),
        if (isNoTakeoff)
          _chip('試跳', '未起跳', const Color(0xFFB45309))
        else if (isFoul)
          _chip(
            '跳遠成績',
            [
              if (distance != null) '${distance.toStringAsFixed(2)} m',
              overLine != null && overLine < 0 ? '犯規（越線 ${(overLine.abs() * 100).round()} cm）' : '犯規',
            ].join(' · '),
            const Color(0xFFB91C1C),
          )
        else if (distance != null)
          _chip('跳遠成績', '${distance.toStringAsFixed(2)} m', const Color(0xFF15803D)),
        if (info.avgStepLength != null) _chip('平均步幅', '${info.avgStepLength!.toStringAsFixed(2)} m', null),
        if (longJump == null && steps?.avgCadenceSpm != null)
          _chip('平均步頻', '${steps!.avgCadenceSpm!.toStringAsFixed(2)} spm', null),
        _chip('相機', '${info.cameraCount} 台', null),
      ],
    );
  }

  Widget _chip(String label, String value, Color? accent) {
    final color = accent ?? const Color(0xFF374151);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent == null ? Colors.white : accent.withAlpha(22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent == null ? const Color(0xFFE5E7EB) : accent.withAlpha(60)),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label  ',
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
            ),
            TextSpan(
              text: value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
