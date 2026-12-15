import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Last strides before the board, with the classic rhythm check (penultimate long, last short).
class StrideRhythm extends StatelessWidget {
  final List<double> strides;
  final bool judge;

  const StrideRhythm({super.key, required this.strides, this.judge = true});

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
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: LongJumpColors.ink,
              ),
            ),
            if (judge && n >= 2) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  rhythm
                      ? context.l10n.reviewTypicalRhythm
                      : context.l10n.reviewFinalStepNotShorter,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 11,
                    color: rhythm ? LongJumpColors.good : LongJumpColors.ink2,
                  ),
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
                        color: LongJumpColors.ink,
                        fontFeatures: tabularDigits,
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
                      style: const TextStyle(fontSize: 11, color: LongJumpColors.muted),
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
