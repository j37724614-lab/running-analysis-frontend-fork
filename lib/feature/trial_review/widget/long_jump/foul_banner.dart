import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/utils/locale_provider.dart';

/// A foul: the measured distance stays the headline, flagged by the red judge's flag and how far past the line.
class FoulBanner extends StatelessWidget {
  final LongJumpResult result;

  const FoulBanner({super.key, required this.result});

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
            child: CustomPaint(painter: _JudgeFlagPainter(color: LongJumpColors.bad)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.reviewDistanceFromLine,
                  style: TextStyle(fontSize: 12, color: LongJumpColors.ink2, letterSpacing: 0.5),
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
                            color: LongJumpColors.ink,
                            height: 1.1,
                            fontFeatures: tabularDigits,
                          ),
                        ),
                        if (result.headlineM != null) ...[
                          const SizedBox(width: 6),
                          const Text(
                            'm',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: LongJumpColors.ink2,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: LongJumpColors.bad,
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
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: LongJumpColors.bad,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (result.actualM != null)
                      context.l10n.reviewActualDistanceLabel(result.actualM!.toStringAsFixed(2)),
                    context.l10n.reviewFoulNoResult,
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2),
                ),
                if (result.takeoff?.uncertain ?? false) ...[
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.reviewNearLineCaution,
                    style: TextStyle(
                      fontSize: 12,
                      color: LongJumpColors.warn,
                      fontWeight: FontWeight.w600,
                    ),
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
