import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Board contact and flight drawn to scale on one bar.
class PhaseBar extends StatelessWidget {
  final double contactS;
  final double flightS;

  /// When it happened, under the bar (no such line when all are null).
  final LongJumpEvent? td;
  final LongJumpEvent? to;
  final LongJumpEvent? landing;

  const PhaseBar({
    super.key,
    required this.contactS,
    required this.flightS,
    this.td,
    this.to,
    this.landing,
  });

  @override
  Widget build(BuildContext context) {
    final total = contactS + flightS;
    final contactFlex = math.max(1, (contactS / total * 1000).round());
    final flightFlex = math.max(1, (flightS / total * 1000).round());
    String t(LongJumpEvent? e) => e == null ? '' : shownTime(e);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.reviewTakeoffPhases,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: LongJumpColors.ink),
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
                        color: LongJumpColors.landing,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (td != null || to != null || landing != null) ...[
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              const style = TextStyle(fontSize: 11, color: LongJumpColors.muted);
              final boundary = constraints.maxWidth * contactS / total;
              return SizedBox(
                height: 16,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      child: Text(context.l10n.reviewPhaseTd(t(td)), style: style),
                    ),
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
      ],
    );
  }
}
