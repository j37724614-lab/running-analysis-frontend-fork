import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/result_parts.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';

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
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: LongJumpColors.ink,
                ),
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
          style: const TextStyle(fontSize: 13, color: LongJumpColors.ink2, height: 1.4),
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
        Text(
          context.l10n.reviewLossDiagramScale,
          style: TextStyle(fontSize: 11, color: LongJumpColors.muted),
        ),
        const SizedBox(height: 12),
        _lossRow(
          context.l10n.reviewActualFromToe,
          '${actual.toStringAsFixed(2)} m',
          LongJumpColors.ink2,
        ),
        _lossRow(
          context.l10n.reviewOfficialFromLineFull,
          '${official.toStringAsFixed(2)} m',
          LongJumpColors.ink,
        ),
        const Divider(height: 18, color: LongJumpColors.line),
        _lossRow(context.l10n.reviewLossDifference, '$lossCm cm', LongJumpColors.warn, bold: true),
        if (lossCm > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              context.l10n.reviewBoardLossExample(actual.toStringAsFixed(2), lossCm.toString()),
              style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2, height: 1.4),
            ),
          ),
        if (takeoffImageUrl != null) ...[
          const SizedBox(height: 16),
          EvidenceImage(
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
          child: Text(label, style: const TextStyle(fontSize: 13, color: LongJumpColors.ink2)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 17 : 15,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: color,
            fontFeatures: tabularDigits,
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
    final runway = Paint()..color = LongJumpColors.runway;
    final sand = Paint()..color = LongJumpColors.sand;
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
      ..color = LongJumpColors.warn.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTRB(toeX, groundY - 3, lineX, groundY + 17), lossPaint);

    // take-off line
    canvas.drawLine(
      Offset(lineX, groundY - 24),
      Offset(lineX, groundY + 24),
      Paint()
        ..color = LongJumpColors.bad
        ..strokeWidth = 2,
    );
    // toe and landing
    canvas.drawCircle(Offset(toeX, groundY), 5, Paint()..color = LongJumpColors.warn);
    canvas.drawCircle(Offset(landX, groundY + 7), 5, Paint()..color = LongJumpColors.landing);

    _label(
      canvas,
      l10n.reviewToe,
      Offset(toeX, groundY + 20),
      LongJumpColors.warn,
      align: TextAlign.left,
    );
    _label(canvas, l10n.reviewTakeoffLine, Offset(lineX, groundY + 26), LongJumpColors.bad);
    _label(
      canvas,
      l10n.reviewLanding,
      Offset(landX, groundY + 20),
      LongJumpColors.landing,
      align: TextAlign.right,
    );
    _label(
      canvas,
      l10n.reviewLossDistance((lossM * 100).round().toString()),
      Offset((toeX + lineX) / 2, groundY - 22),
      LongJumpColors.warn,
      bold: true,
    );

    // brackets: actual (toe → landing) on top, official (line → landing) below the ground
    _bracket(
      canvas,
      toeX,
      landX,
      16,
      l10n.reviewLossActual(actualM.toStringAsFixed(2)),
      LongJumpColors.ink2,
    );
    _bracket(
      canvas,
      lineX,
      landX,
      groundY + 46,
      l10n.reviewLossOfficial(officialM.toStringAsFixed(2)),
      LongJumpColors.ink,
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
          fontFeatures: tabularDigits,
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
