// What the anchors look like: the parts the upload dialog, its guided tour and the recording screen
// draw the same way. The rules for placing and moving points are in anchor_editor.dart.
import 'package:flutter/material.dart';
import 'package:frontend/feature/anchor/anchor_editor.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Points 1–6: top left, top right, bottom right, bottom left, top middle, bottom middle.
const anchorColors = [
  Color(0xFF4FC3F7),
  Color(0xFF81C784),
  Color(0xFFFFB74D),
  Color(0xFFE57373),
  Color(0xFFCE93D8),
  Color(0xFFFFCC80),
];

List<String> anchorLabels(BuildContext context) {
  final l10n = context.l10n;
  return [l10n.point1, l10n.point2, l10n.point3, l10n.point4, l10n.point5, l10n.point6];
}

/// What to do next on the picture, for the badge above it; null once the points are ready. [pit]:
/// the corners are the sand pit's (the long-jump pit camera), otherwise the runway's.
({String text, Color color})? anchorNextStep(
  BuildContext context,
  AnchorEditor editor, {
  required bool pit,
}) {
  final l10n = context.l10n;
  if (editor.isReady) return null;
  if (editor.isComplete) return (text: l10n.anchorMoveMiddlePoints, color: anchorColors[4]);
  final corner = editor.points.length;
  final cornerText = [
    l10n.anchorCorner1,
    l10n.anchorCorner2,
    l10n.anchorCorner3,
    l10n.anchorCorner4,
  ];
  final area = pit ? l10n.anchorAreaPit : l10n.anchorAreaRunway;
  return (text: cornerText[corner](area), color: anchorColors[corner]);
}

/// A small sketch of the six numbered points, so the distances asked for (point 1 to point 5, ...)
/// can be found without the picture.
class AnchorPointsSketch extends StatelessWidget {
  const AnchorPointsSketch({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    // the field labels say the same in words
    child: SizedBox(width: 220, height: 96, child: CustomPaint(painter: _SketchPainter())),
  );
}

class _SketchPainter extends CustomPainter {
  const _SketchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    final corners = [at(0.10, 0.16), at(0.92, 0.12), at(0.96, 0.84), at(0.05, 0.88)];
    // 5 and 6 off the middle, as they are once moved onto the marks
    final points = [
      ...corners,
      Offset.lerp(corners[0], corners[1], 0.4)!,
      Offset.lerp(corners[3], corners[2], 0.4)!,
    ];
    final line = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas
      ..drawPath(Path()..addPolygon(corners, true), line)
      ..drawLine(points[4], points[5], line);
    for (final (i, point) in points.indexed) {
      canvas.drawCircle(point, 9, Paint()..color = anchorColors[i]);
      final label = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, point - Offset(label.width / 2, label.height / 2));
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) => false;
}

/// The lines between the six points, as (from, to, colour): left 4-1, right 2-3, top 1-5-2,
/// bottom 3-6-4, middle 5-6.
const _edges = [(3, 0, 3), (1, 2, 1), (0, 4, 0), (4, 1, 0), (2, 5, 2), (5, 3, 2), (4, 5, 4)];

/// The two sizes of the same parts: a small picture in a dialog, or the camera on the whole screen.
class AnchorLook {
  const AnchorLook._({
    required this.markerSize,
    required this.activeMarkerSize,
    required this.markerFontSize,
    required this.markerGlow,
    required this.activeMarkerGlow,
    required this.activeMarkerBlur,
    required this.labelPadding,
    required this.lineWidth,
    required this.activeLineWidth,
    required this.lineOpacity,
    required this.fillOpacity,
    required this.magnifierRadius,
    required this.magnifierLift,
    required this.magnifierGlow,
    required this.magnifierBlur,
    required this.magnifierSpread,
    required this.crossGap,
    required this.crossLength,
    required this.crossWidth,
    required this.crossOpacity,
    required this.crossDot,
    required this.badgePadding,
    required this.badgeRadius,
    required this.badgeFontSize,
    required this.badgeFontFamily,
    required this.editButtonPadding,
    required this.confirmButtonPadding,
    required this.editIconSize,
    required this.editFontSize,
    required this.confirmIconSize,
    required this.confirmFontSize,
  });

  static const dialog = AnchorLook._(
    markerSize: 28,
    activeMarkerSize: 34,
    markerFontSize: 12,
    markerGlow: 0.5,
    activeMarkerGlow: 0.8,
    activeMarkerBlur: 14,
    labelPadding: 4,
    lineWidth: 2,
    activeLineWidth: 2.5,
    lineOpacity: 0.75,
    fillOpacity: 0.08,
    magnifierRadius: 54,
    magnifierLift: 54 * 2.6 + 8,
    magnifierGlow: 0.4,
    magnifierBlur: 12,
    magnifierSpread: 2,
    crossGap: 5,
    crossLength: 14,
    crossWidth: 1.5,
    crossOpacity: 0.92,
    crossDot: 3.5,
    badgePadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    badgeRadius: 20,
    badgeFontSize: 12,
    badgeFontFamily: null,
    editButtonPadding: null,
    confirmButtonPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    editIconSize: 16,
    editFontSize: 13,
    confirmIconSize: 18,
    confirmFontSize: 14,
  );

  static const camera = AnchorLook._(
    markerSize: 30,
    activeMarkerSize: 36,
    markerFontSize: 13,
    markerGlow: 0.55,
    activeMarkerGlow: 0.85,
    activeMarkerBlur: 16,
    labelPadding: 5,
    lineWidth: 2.2,
    activeLineWidth: 2.8,
    lineOpacity: 0.8,
    fillOpacity: 0.10,
    magnifierRadius: 60,
    magnifierLift: 60 * 2.4 + 10,
    magnifierGlow: 0.45,
    magnifierBlur: 14,
    magnifierSpread: 3,
    crossGap: 6,
    crossLength: 16,
    crossWidth: 1.6,
    crossOpacity: 0.9,
    crossDot: 4,
    badgePadding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    badgeRadius: 22,
    badgeFontSize: 15,
    badgeFontFamily: 'NotoSansTC',
    editButtonPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    confirmButtonPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    editIconSize: 14,
    editFontSize: 12,
    confirmIconSize: 16,
    confirmFontSize: 13,
  );

  final double markerSize;
  final double activeMarkerSize;
  final double markerFontSize;
  final double markerGlow;
  final double activeMarkerGlow;
  final double activeMarkerBlur;
  final double labelPadding;
  final double lineWidth;
  final double activeLineWidth;
  final double lineOpacity;
  final double fillOpacity;
  final double magnifierRadius;

  /// How far the magnifier's top is above the finger.
  final double magnifierLift;
  final double magnifierGlow;
  final double magnifierBlur;
  final double magnifierSpread;
  final double crossGap;
  final double crossLength;
  final double crossWidth;
  final double crossOpacity;
  final double crossDot;
  final EdgeInsets badgePadding;
  final double badgeRadius;
  final double badgeFontSize;
  final String? badgeFontFamily;
  final EdgeInsets? editButtonPadding;
  final EdgeInsets confirmButtonPadding;
  final double editIconSize;
  final double editFontSize;
  final double confirmIconSize;
  final double confirmFontSize;
}

/// The lines and the markers of the placed points, to be stacked over the picture.
List<Widget> buildAnchorPoints(
  BuildContext context, {
  required List<Offset> points,
  required Size pictureSize,
  required int? dragged,
  required int? selected,
  required AnchorLook look,
  CustomPainter? linePainter,
}) {
  final labels = anchorLabels(context);
  return [
    if (points.length >= 2)
      Positioned.fill(
        child: CustomPaint(
          painter: linePainter ?? AnchorQuadPainter(points: points, dragged: dragged, look: look),
        ),
      ),
    for (final (i, point) in points.indexed)
      Positioned(
        left: point.dx * pictureSize.width,
        top: point.dy * pictureSize.height,
        child: AnchorMarker(
          index: i,
          label: labels[i],
          isActive: i == dragged || i == selected,
          look: look,
        ),
      ),
  ];
}

/// A numbered point with its name below; the number's centre is on the point.
class AnchorMarker extends StatelessWidget {
  const AnchorMarker({
    super.key,
    required this.index,
    required this.label,
    required this.isActive,
    required this.look,
  });

  /// 0–5.
  final int index;
  final String label;

  /// Being dragged, or chosen with its button.
  final bool isActive;
  final AnchorLook look;

  @override
  Widget build(BuildContext context) {
    final color = anchorColors[index];
    final size = isActive ? look.activeMarkerSize : look.markerSize;

    return Transform.translate(
      offset: Offset(0, -size / 2),
      child: FractionalTranslation(
        translation: const Offset(-0.5, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(
                  color: isActive ? Colors.white : Colors.white70,
                  width: isActive ? 2.5 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(
                      alpha: isActive ? look.activeMarkerGlow : look.markerGlow,
                    ),
                    blurRadius: isActive ? look.activeMarkerBlur : 8,
                    spreadRadius: isActive ? 3 : 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: look.markerFontSize + (isActive ? 2 : 0),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: EdgeInsets.symmetric(horizontal: look.labelPadding, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isActive ? 1.0 : 0.85),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansTC',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The area the anchors mark; until all six are placed, the line through the corners so far.
class AnchorQuadPainter extends CustomPainter {
  const AnchorQuadPainter({required this.points, required this.look, this.dragged});

  /// Normalised (0–1).
  final List<Offset> points;
  final int? dragged;
  final AnchorLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final at = [for (final p in points) Offset(p.dx * size.width, p.dy * size.height)];
    final edges = points.length == 6
        ? _edges
        : [for (var i = 0; i < points.length - 1; i++) (i, i + 1, i)];

    for (final (from, to, color) in edges) {
      final isActive = dragged == from || dragged == to;
      canvas.drawLine(
        at[from],
        at[to],
        Paint()
          ..style = PaintingStyle.stroke
          ..color = anchorColors[color].withValues(alpha: isActive ? 1.0 : look.lineOpacity)
          ..strokeWidth = isActive ? look.activeLineWidth : look.lineWidth,
      );
    }
    if (points.length == 6) {
      canvas.drawPath(
        Path()..addPolygon(at.sublist(0, 4), true),
        Paint()..color = const Color(0xFF2979FF).withValues(alpha: look.fillOpacity),
      );
    }
  }

  @override
  bool shouldRepaint(AnchorQuadPainter old) => true; // the editor moves points in the same list
}

/// The saved anchor quad drawn over the live preview, in the same box as the anchor editor, so a
/// camera that was knocked shows its anchors off the marks on the ground.
class SavedAnchorOverlay extends StatelessWidget {
  const SavedAnchorOverlay({super.key, required this.points});

  /// Normalised (0–1) points 1–6.
  final List<Offset> points;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SavedAnchorPainter(points), size: Size.infinite);
}

class _SavedAnchorPainter extends CustomPainter {
  const _SavedAnchorPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length != 6) return;
    final pts = [for (final p in points) Offset(p.dx * size.width, p.dy * size.height)];
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke;
    final line = Paint()
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    for (final (a, b, colour) in _edges) {
      canvas.drawLine(pts[a], pts[b], shadow);
      canvas.drawLine(pts[a], pts[b], line..color = anchorColors[colour]);
    }
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(pts[i], 6, Paint()..color = Colors.white);
      canvas.drawCircle(pts[i], 4.5, Paint()..color = anchorColors[i]);
      final text = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(blurRadius: 3, color: Colors.black)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, pts[i] + const Offset(7, -16));
    }
  }

  @override
  bool shouldRepaint(_SavedAnchorPainter old) => old.points != points;
}

/// Shows the place under the finger enlarged, above the finger and inside the picture.
class AnchorMagnifier extends StatelessWidget {
  const AnchorMagnifier({
    super.key,
    required this.points,
    required this.dragged,
    required this.pictureSize,
    required this.look,
    required this.picture,
    this.showsOtherPoints = false,
  });

  static const _zoom = 2.8;
  static const _borderWidth = 2.5;

  final List<Offset> points;
  final int dragged;
  final Size pictureSize;
  final AnchorLook look;

  /// The whole picture; null when there is none.
  final Widget? picture;

  /// Also marks the points near the dragged one.
  final bool showsOtherPoints;

  @override
  Widget build(BuildContext context) {
    final radius = look.magnifierRadius;
    final color = anchorColors[dragged];
    final enlarged = pictureSize * _zoom;
    final finger = Offset(
      points[dragged].dx * pictureSize.width,
      points[dragged].dy * pictureSize.height,
    );
    // where the enlarged picture goes, inside the border, to have the finger's place in the middle
    const border = Offset(_borderWidth, _borderWidth);
    final shift = Offset(radius, radius) - border - finger * _zoom;

    return Positioned(
      left: (finger.dx - radius).clamp(0.0, pictureSize.width - radius * 2),
      top: (finger.dy - look.magnifierLift).clamp(0.0, pictureSize.height - radius * 2),
      child: Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: _borderWidth),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: look.magnifierGlow),
              blurRadius: look.magnifierBlur,
              spreadRadius: look.magnifierSpread,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          clipBehavior: Clip.none, // the circle above clips; the stack's own edge is inside it
          children: [
            if (picture == null)
              Container(color: Colors.black87)
            else
              Positioned(
                left: shift.dx,
                top: shift.dy,
                width: enlarged.width,
                height: enlarged.height,
                child: picture!,
              ),
            Positioned.fill(
              child: CustomPaint(
                painter: _CrosshairPainter(
                  color: color,
                  look: look,
                  others: [
                    if (showsOtherPoints)
                      for (final (i, p) in points.indexed)
                        if (i != dragged)
                          (
                            Offset(p.dx * enlarged.width, p.dy * enlarged.height) + shift,
                            anchorColors[i],
                          ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter({required this.color, required this.look, required this.others});

  final Color color;
  final AnchorLook look;
  final List<(Offset, Color)> others;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (position, color) in others) {
      canvas.drawCircle(position, 5, Paint()..color = color.withValues(alpha: 0.8));
    }

    final center = size.center(Offset.zero);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: look.crossOpacity)
      ..strokeWidth = look.crossWidth
      ..style = PaintingStyle.stroke;
    // the lines stop short of the dot, so they do not hide the place it is on
    for (final direction in const [Offset(-1, 0), Offset(1, 0), Offset(0, -1), Offset(0, 1)]) {
      canvas.drawLine(
        center + direction * look.crossGap,
        center + direction * (look.crossGap + look.crossLength),
        line,
      );
    }
    canvas.drawCircle(center, look.crossDot, Paint()..color = color);
    canvas.drawCircle(
      center,
      look.crossDot,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_CrosshairPainter old) => true;
}

/// Names the point to place next. It pulses on its own, so the screen around it is not rebuilt.
class AnchorNextBadge extends StatefulWidget {
  const AnchorNextBadge({super.key, required this.text, required this.color, required this.look});

  final String text;
  final Color color;
  final AnchorLook look;

  @override
  State<AnchorNextBadge> createState() => _AnchorNextBadgeState();
}

class _AnchorNextBadgeState extends State<AnchorNextBadge> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);
  late final _scale = Tween<double>(
    begin: 0.85,
    end: 1.15,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: Container(
      padding: widget.look.badgePadding,
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(widget.look.badgeRadius),
      ),
      child: Text(
        widget.text,
        style: TextStyle(
          color: Colors.white,
          fontSize: widget.look.badgeFontSize,
          fontWeight: FontWeight.bold,
          fontFamily: widget.look.badgeFontFamily,
        ),
      ),
    ),
  );
}

/// Undo or clear; greyed out when there is nothing to take back ([onPressed] null).
class AnchorEditButton extends StatelessWidget {
  const AnchorEditButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.look,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final AnchorLook look;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white38,
        backgroundColor: Colors.white.withValues(alpha: isEnabled ? 0.08 : 0.03),
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.03),
        side: BorderSide(color: isEnabled ? Colors.white38 : Colors.white12),
        padding: look.editButtonPadding,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: look.editIconSize),
      label: Text(label, style: TextStyle(fontSize: look.editFontSize)),
    );
  }
}

class AnchorConfirmButton extends StatelessWidget {
  const AnchorConfirmButton({super.key, required this.onPressed, required this.look});

  final VoidCallback? onPressed;
  final AnchorLook look;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF00BFA5);
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: color.withValues(alpha: 0.22),
        disabledForegroundColor: Colors.white.withValues(alpha: 0.45),
        padding: look.confirmButtonPadding,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: onPressed != null ? Colors.transparent : color.withValues(alpha: 0.35),
          ),
        ),
      ),
      icon: Icon(Icons.check_circle_outline, size: look.confirmIconSize),
      label: Text(
        context.l10n.confirmAnchor,
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: look.confirmFontSize),
      ),
    );
  }
}
