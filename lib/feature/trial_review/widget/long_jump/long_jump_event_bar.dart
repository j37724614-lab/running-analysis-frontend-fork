import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Buttons that jump the review video to the take-off / landing frames.
class LongJumpEventBar extends ConsumerWidget {
  final String runSessionId;

  const LongJumpEventBar({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(longJumpResultProvider(runSessionId)).value;
    final times = r?.videoTimes;
    if (r == null || times == null || !r.jumped) return const SizedBox.shrink();
    final controller = ref.watch(trialVideoControllerProvider(runSessionId)).value;

    Widget button(String label, String time, double? seconds, Color color, IconData icon) =>
        Expanded(
          child: _EventButton(
            label: label,
            time: time,
            icon: icon,
            color: color,
            onTap: seconds == null || controller == null
                ? null
                : () => controller.seekTo(
                    times.cameraIndex,
                    Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round()),
                  ),
          ),
        );

    String at(LongJumpEvent? e) => e == null ? '—' : shownTime(e);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              button(
                r.isFoul ? context.l10n.reviewFoulTouchdown : context.l10n.reviewTouchdownEvent,
                r.isFoul && (r.takeoffBehindLineM ?? 0) < 0
                    ? '${at(r.boardContact)} · ${shownSignedCm(context.l10n, r.takeoffBehindLineM!)}'
                    : at(r.boardContact),
                times.boardContactS,
                r.isFoul ? LongJumpColors.bad : const Color(0xFF475569),
                r.isFoul ? Icons.flag : Icons.directions_run,
              ),
              const SizedBox(width: 8),
              button(
                context.l10n.reviewToeOffEvent,
                at(r.toeOff),
                times.toeOffS,
                LongJumpColors.good,
                Icons.flight_takeoff,
              ),
              const SizedBox(width: 8),
              button(
                context.l10n.reviewSandContact,
                at(r.sandLanding),
                times.sandLandingS,
                LongJumpColors.landing,
                Icons.flight_land,
              ),
            ],
          ),
          if (r.review?.timesEstimated == true)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                context.l10n.reviewTimesEstimated,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EventButton extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  final Color color;

  /// Null: the video or the moment in it is not known (yet).
  final VoidCallback? onTap;

  const _EventButton({
    required this.label,
    required this.time,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LongJumpColors.line),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: onTap == null ? LongJumpColors.muted : color),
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
                        color: LongJumpColors.ink,
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 11,
                        color: LongJumpColors.muted,
                        fontFeatures: tabularDigits,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
