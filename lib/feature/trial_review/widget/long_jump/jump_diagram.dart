import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Side view of runway, board and pit to scale (metres from the take-off line): approach footprints,
/// take-off point, flight arc and landing with the measured distance -- or, for a failed attempt, the
/// footprints running past the line.
class JumpDiagram extends StatelessWidget {
  final List<double> approach;
  final List<double> strides;
  final double? takeoffX;
  final double? landingX;
  final double boardOffsetM;
  final List<double> failedMarks;
  final bool mirror;

  /// Foul: take-off past the line, distance only for reference.
  final bool foul;

  const JumpDiagram._({
    required this.approach,
    required this.strides,
    required this.takeoffX,
    required this.landingX,
    required this.boardOffsetM,
    required this.failedMarks,
    this.mirror = false,
    this.foul = false,
  });

  factory JumpDiagram.forJump(LongJumpResult r) {
    final behind = r.takeoffBehindLineM;
    return JumpDiagram._(
      approach: r.approach?.contacts.map((c) => c.fromLineM).toList() ?? const [],
      strides: r.approach?.strideLengthsM ?? const [],
      takeoffX: behind == null ? null : -behind,
      landingX: r.officialM,
      boardOffsetM: r.boardOffsetM ?? 2.0,
      failedMarks: const [],
      mirror: r.runsLeft,
      foul: r.isFoul,
    );
  }

  factory JumpDiagram.forFailure(LongJumpFailure f, {bool mirror = false}) => JumpDiagram._(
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
        color: LongJumpColors.tile,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LongJumpColors.line),
      ),
      child: CustomPaint(painter: _JumpDiagramPainter(context.l10n, this), size: Size.infinite),
    );
  }
}

class _JumpDiagramPainter extends CustomPainter {
  final AppLocalizations l10n;
  final JumpDiagram jump;

  const _JumpDiagramPainter(this.l10n, this.jump);

  @override
  void paint(Canvas canvas, Size size) => _JumpDrawing(canvas, size, l10n, jump)
    ..ground()
    ..takeoffLine()
    ..metreTicks()
    ..approachFootprints()
    ..failedAttempt()
    ..flight();

  @override
  bool shouldRepaint(_JumpDiagramPainter old) => old.l10n != l10n || old.jump != jump;
}

/// One painting of [jump]: the scale, and each part of the picture. Later parts cover earlier ones.
class _JumpDrawing {
  final Canvas canvas;
  final Size size;
  final AppLocalizations l10n;
  final JumpDiagram jump;

  static const _sidePadding = 14.0;

  /// Thickness of the ground.
  static const _band = 14.0;

  /// Height of the line with the measured distance.
  static const _dimensionY = 20.0;

  _JumpDrawing(this.canvas, this.size, this.l10n, this.jump);

  /// Everything that has to fit in the picture.
  late final marks = [...jump.approach, ...jump.failedMarks, ?jump.takeoffX, ?jump.landingX];
  late final xMin = math
      .min(-4.0, (marks.isEmpty ? -4.0 : marks.reduce(math.min)) - 0.6)
      .floorToDouble();
  late final xMax = math
      .max(jump.boardOffsetM + 3.0, (marks.isEmpty ? 4.0 : marks.reduce(math.max)) + 0.8)
      .ceilToDouble();

  /// Pixels per metre.
  late final scale = (size.width - 2 * _sidePadding) / (xMax - xMin);
  late final groundTop = size.height * 0.62;
  late final bandMid = groundTop + _band / 2;

  /// Where [x] metres from the take-off line is. With mirror the run goes to the left, like the
  /// athlete in the pit camera video.
  double px(double x) => jump.mirror
      ? size.width - _sidePadding - (x - xMin) * scale
      : _sidePadding + (x - xMin) * scale;

  Rect span(double a, double b) =>
      Rect.fromLTRB(math.min(px(a), px(b)), groundTop, math.max(px(a), px(b)), groundTop + _band);

  /// Runway, then pit.
  void ground() {
    canvas.drawRRect(
      RRect.fromRectAndRadius(span(xMin, jump.boardOffsetM), const Radius.circular(3)),
      Paint()..color = LongJumpColors.runway,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(span(jump.boardOffsetM, xMax), const Radius.circular(3)),
      Paint()..color = LongJumpColors.sand,
    );
    final firstMark = marks.isEmpty ? xMax : marks.reduce(math.min);
    if (firstMark - xMin > 1.6) {
      _inward(
        l10n.reviewRunway,
        px(xMin),
        groundTop + 1.5,
        9.5,
        const Color(0xFF7C2D12),
        fromLeft: !jump.mirror,
        bold: true,
      );
    }
    _inward(
      l10n.reviewSandpit,
      px(xMax),
      groundTop - 14,
      9.5,
      const Color(0xFF92400E),
      fromLeft: jump.mirror,
      bold: true,
    );
  }

  void takeoffLine() {
    canvas.drawRect(
      Rect.fromLTRB(
        math.min(px(-0.2), px(0)),
        groundTop + 1,
        math.max(px(-0.2), px(0)),
        groundTop + _band - 1,
      ),
      Paint()..color = Colors.white,
    );
    final failed = jump.failedMarks.isNotEmpty;
    final lineColor = failed || jump.foul ? LongJumpColors.bad : LongJumpColors.ink;
    canvas.drawLine(
      Offset(px(0), groundTop - 4),
      Offset(px(0), groundTop + _band + 2),
      Paint()
        ..color = lineColor
        ..strokeWidth = 2,
    );
    _dashed(
      Path()
        ..moveTo(px(0), _dimensionY)
        ..lineTo(px(0), groundTop - 4),
      Paint()
        ..color = lineColor.withAlpha(110)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
    if (failed || jump.landingX == null) {
      _text(
        l10n.reviewTakeoffLine,
        Offset(px(0), _dimensionY - 16),
        10.5,
        lineColor,
        center: true,
        bold: true,
      );
    }
  }

  void metreTicks() {
    for (var x = xMin; x <= xMax + 1e-6; x += 1) {
      final tickX = px(x);
      canvas.drawLine(
        Offset(tickX, groundTop + _band),
        Offset(tickX, groundTop + _band + 4),
        Paint()..color = LongJumpColors.muted,
      );
      final last = x + 1 > xMax + 1e-6;
      if (last || x.round() % (scale < 28 ? 2 : 1) == 0) {
        final label = last ? '${x.toStringAsFixed(0)} m' : x.toStringAsFixed(0);
        final shift = last ? (jump.mirror ? 8.0 : -8.0) : 0.0;
        _text(
          label,
          Offset(tickX + shift, groundTop + _band + 5),
          9.5,
          LongJumpColors.muted,
          center: true,
        );
      }
    }
  }

  /// With the stride lengths between them.
  void approachFootprints() {
    final dot = Paint()..color = const Color(0xFF64748B);
    for (var i = 0; i < jump.approach.length; i++) {
      canvas.drawCircle(Offset(px(jump.approach[i]), bandMid), 4.2, dot);
      if (i > 0 && i - 1 < jump.strides.length) {
        final mid = (px(jump.approach[i - 1]) + px(jump.approach[i])) / 2;
        _text(
          jump.strides[i - 1].toStringAsFixed(2),
          Offset(mid, groundTop - 14),
          9.5,
          LongJumpColors.ink2,
          center: true,
        );
      }
    }
  }

  /// Contacts before the line grey, past the line red.
  void failedAttempt() {
    for (final x in jump.failedMarks) {
      canvas.drawCircle(
        Offset(px(x), bandMid),
        4.2,
        Paint()..color = x > 0 ? LongJumpColors.bad : const Color(0xFF64748B),
      );
    }
    if (jump.failedMarks.any((x) => x > 0)) {
      final firstPast = jump.failedMarks.where((x) => x > 0).reduce(math.min);
      _inward(
        jump.mirror ? '← ${l10n.reviewPassedWithoutJump}' : '${l10n.reviewPassedWithoutJump} →',
        px(math.max(0.3, firstPast)),
        groundTop - 26,
        11,
        LongJumpColors.bad,
        fromLeft: !jump.mirror,
        bold: true,
      );
    }
  }

  /// Flight arc, take-off, landing and the measured distance.
  void flight() {
    final takeoffX = jump.takeoffX, landingX = jump.landingX;
    if (takeoffX == null || landingX == null) return;
    final start = Offset(px(takeoffX), groundTop);
    final end = Offset(px(landingX), groundTop);
    final peakY = _dimensionY + 22;
    final control = Offset((start.dx + end.dx) / 2, 2 * peakY - groundTop);
    final arc = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    _dashed(
      arc,
      Paint()
        ..color = LongJumpColors.landing.withAlpha(150)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      start,
      5.5,
      Paint()..color = jump.foul ? LongJumpColors.bad : LongJumpColors.good,
    );
    canvas.drawCircle(
      start,
      5.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(end, 6, Paint()..color = LongJumpColors.landing);
    canvas.drawCircle(
      end,
      6,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _text(
      l10n.reviewTakeoff,
      Offset(start.dx, groundTop + _band + 18),
      10,
      jump.foul ? LongJumpColors.bad : LongJumpColors.good,
      center: true,
      bold: true,
    );
    _text(
      l10n.reviewLanding,
      Offset(end.dx, groundTop + _band + 18),
      10,
      LongJumpColors.landing,
      center: true,
      bold: true,
    );
    if (jump.foul && takeoffX > 0) {
      _text(
        l10n.reviewDiagramOverLine((takeoffX * 100).round().toString()),
        Offset(start.dx, groundTop - 30),
        10.5,
        LongJumpColors.bad,
        center: true,
        bold: true,
      );
    }
    _measuredDistance(landingX, end.dx);
  }

  /// From the take-off line to the landing, also for a foul.
  void _measuredDistance(double landingX, double landing) {
    final dim = Paint()
      ..color = LongJumpColors.ink
      ..strokeWidth = 1.2;
    final from = px(0);
    canvas.drawLine(Offset(from, _dimensionY), Offset(landing, _dimensionY), dim);
    canvas.drawLine(Offset(from, _dimensionY - 5), Offset(from, _dimensionY + 5), dim);
    canvas.drawLine(Offset(landing, _dimensionY - 5), Offset(landing, _dimensionY + 5), dim);
    final label = jump.foul
        ? l10n.reviewLineToLandingFoul(landingX.toStringAsFixed(2))
        : l10n.reviewLineToLanding(landingX.toStringAsFixed(2));
    final painter = _layout(
      label,
      12,
      jump.foul ? LongJumpColors.bad : LongJumpColors.ink,
      bold: true,
    );
    final labelCenter = Offset((from + landing) / 2, _dimensionY);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: labelCenter, width: painter.width + 12, height: painter.height + 4),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.white,
    );
    painter.paint(canvas, labelCenter - Offset(painter.width / 2, painter.height / 2));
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

  void _dashed(Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, math.min(distance + 6, metric.length)), paint);
        distance += 10;
      }
    }
  }
}
