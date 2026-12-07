import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// The long-jump loading animation: the last step onto the board, takeoff, flight and
/// landing seated in the sand, looping. It draws the same scene as the web loading screen
/// in web/index.html, so the web page and the app open the same way.
class LongJumpSplashAnimation extends StatefulWidget {
  const LongJumpSplashAnimation({super.key});

  @override
  State<LongJumpSplashAnimation> createState() => _LongJumpSplashAnimationState();
}

class _LongJumpSplashAnimationState extends State<LongJumpSplashAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: ((LongJumpScene.loopEnd - LongJumpScene.loopStart) * 1000).round(),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AspectRatio(
      aspectRatio: LongJumpScene.viewBox.width / LongJumpScene.viewBox.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = still
              ? LongJumpScene.takeoffEnd + 0.25
              : LongJumpScene.loopStart +
                    _controller.value * (LongJumpScene.loopEnd - LongJumpScene.loopStart);
          return CustomPaint(painter: _LongJumpPainter(LongJumpScene.frameAt(t)));
        },
      ),
    );
  }
}

/// [leg]: (thigh angle, knee bend); [arm]: (upper-arm angle, elbow bend); [lean]: torso lean.
/// Angles are measured from straight down, positive towards the jump direction.
class _Pose {
  final double lean;
  final (double, double) legA, legB, armA, armB;

  const _Pose({
    required this.lean,
    required this.legA,
    required this.legB,
    required this.armA,
    required this.armB,
  });

  static (double, double) _pair((double, double) a, (double, double) b, double k) =>
      (lerpDouble(a.$1, b.$1, k)!, lerpDouble(a.$2, b.$2, k)!);

  _Pose lerpTo(_Pose b, double k) => _Pose(
    lean: lerpDouble(lean, b.lean, k)!,
    legA: _pair(legA, b.legA, k),
    legB: _pair(legB, b.legB, k),
    armA: _pair(armA, b.armA, k),
    armB: _pair(armB, b.armB, k),
  );
}

/// One frame of the scene, in the coordinates of [LongJumpScene.viewBox] (y points down).
class LongJumpFrame {
  /// Hip, knee, ankle of the near ([legA]) and far ([legB]) leg.
  final List<Offset> legA, legB;

  /// Shoulder, elbow, hand of the near ([armA]) and far ([armB]) arm.
  final List<Offset> armA, armB;
  final Offset hip, shoulder, head;
  final double runnerOpacity;
  final bool boardGlow;
  final List<Offset> trail;
  final double trailOpacity;
  final List<({Offset center, double radius, double opacity})> sand;
  final double markOpacity;

  const LongJumpFrame({
    required this.legA,
    required this.legB,
    required this.armA,
    required this.armB,
    required this.hip,
    required this.shoulder,
    required this.head,
    required this.runnerOpacity,
    required this.boardGlow,
    required this.trail,
    required this.trailOpacity,
    required this.sand,
    required this.markOpacity,
  });
}

abstract final class LongJumpScene {
  static const viewBox = Rect.fromLTWH(140, 40, 182, 104);
  static const ground = 126.0; // ankle height with a foot on the ground
  static const boardX = 192.0; // where the takeoff foot lands on the board
  static const landX = 288.0; // where the heels land in the sand

  // Timeline in seconds; the loop plays from [loopStart] to [loopEnd].
  static const takeoffStart = 1.0;
  static const takeoffEnd = 1.16;
  static const landing = 1.66;
  static const seated = 1.84;
  static const _fadeOut = 2.4;
  static const loopEnd = 2.9;
  static const loopStart = takeoffStart - 0.12; // the last step before the board

  static const _thigh = 13.0, _shin = 13.0, _torso = 17.0, _neck = 7.0;
  static const _upperArm = 10.0, _forearm = 9.0;
  static const _stride = 53.0; // distance covered by one full running cycle
  static const _runCycles = 3;
  static const _slide = 3.0; // how far the heels slide on in the sand
  static const _flightPeak = 24.0;

  static const _takeoff = _Pose(lean: 0.15, legA: (-0.45, 0.12), legB: (1.45, 1.8), armA: (1.9, 0.6), armB: (-0.8, 0.9));
  static const _sail = _Pose(lean: 0.1, legA: (1.0, 1.5), legB: (1.2, 1.4), armA: (2.3, 0.3), armB: (2.1, 0.4));
  static const _landingPose = _Pose(lean: 0.5, legA: (1.2, 0.1), legB: (1.25, 0.15), armA: (1.0, 0.3), armB: (0.8, 0.4));
  static const _sit = _Pose(lean: 0.4, legA: (1.95, 0.99), legB: (1.9, 0.9), armA: (1.3, 0.25), armB: (1.15, 0.35));

  // Sand thrown up by the landing: (x speed, y speed, radius), the same every loop.
  static const _sandGrains = [
    (-34.0, -62.0, 1.6), (-18.0, -80.0, 2.0), (-6.0, -95.0, 1.5), (8.0, -88.0, 1.9),
    (20.0, -72.0, 1.4), (32.0, -58.0, 1.8), (44.0, -45.0, 1.3), (-26.0, -48.0, 1.3),
    (14.0, -105.0, 1.2),
  ];

  static double _progress(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  static double _ease(double v) {
    v = v.clamp(0.0, 1.0);
    return v * v * (3 - 2 * v);
  }

  /// Knee and ankle relative to the hip.
  static (Offset, Offset) _legOffset((double, double) leg) {
    final (thigh, bend) = leg;
    final knee = Offset(_thigh * math.sin(thigh), _thigh * math.cos(thigh));
    final shin = thigh - bend;
    return (knee, knee + Offset(_shin * math.sin(shin), _shin * math.cos(shin)));
  }

  /// Running cycle; at phase 0 the near foot strikes the ground.
  static _Pose _runPose(double phi) {
    (double, double) leg(double p) => (0.55 * math.cos(p), 0.3 + 1.5 * math.max(0.0, math.sin(p - math.pi)));
    (double, double) arm(double p) => (-0.7 * math.cos(p), 1.5);
    return _Pose(lean: 0.28, legA: leg(phi), legB: leg(phi + math.pi), armA: arm(phi), armB: arm(phi + math.pi));
  }

  /// The hip that puts the near ankle on [ankle].
  static Offset _anchored(Offset ankle, _Pose pose) => ankle - _legOffset(pose.legA).$2;

  static final _runEndHipX = boardX - _legOffset(_runPose(0).legA).$2.dx;
  static final _runStartHipX = _runEndHipX - _stride * _runCycles;
  static final _takeoffHip = _anchored(const Offset(boardX, ground), _takeoff);
  static final _landingHip = _anchored(const Offset(landX, ground), _landingPose);

  static Offset _flightHip(double s) => Offset(
    lerpDouble(_takeoffHip.dx, _landingHip.dx, s)!,
    lerpDouble(_takeoffHip.dy, _landingHip.dy, s)! - 4 * _flightPeak * s * (1 - s),
  );

  static (_Pose, Offset) _stateAt(double t) {
    if (t < takeoffStart) {
      final x = lerpDouble(_runStartHipX, _runEndHipX, t / takeoffStart)!;
      final pose = _runPose(2 * math.pi * (x - _runStartHipX) / _stride);
      final lowest = math.max(_legOffset(pose.legA).$2.dy, _legOffset(pose.legB).$2.dy);
      return (pose, Offset(x, ground - lowest));
    }
    if (t < takeoffEnd) {
      final pose = _runPose(0).lerpTo(_takeoff, _ease(_progress(t, takeoffStart, takeoffEnd)));
      return (pose, _anchored(const Offset(boardX, ground), pose));
    }
    if (t < landing) {
      final s = _progress(t, takeoffEnd, landing);
      final pose = s < 0.5
          ? _takeoff.lerpTo(_sail, _ease(s / 0.5))
          : _sail.lerpTo(_landingPose, _ease((s - 0.5) / 0.5));
      return (pose, _flightHip(s));
    }
    final k = _ease(_progress(t, landing, seated));
    final pose = _landingPose.lerpTo(_sit, k);
    return (pose, _anchored(Offset(landX + _slide * k, ground), pose));
  }

  static LongJumpFrame frameAt(double t) {
    final (pose, hip) = _stateAt(t);
    final up = Offset(math.sin(pose.lean), -math.cos(pose.lean));
    final shoulder = hip + up * _torso;

    List<Offset> leg((double, double) angles) {
      final (knee, ankle) = _legOffset(angles);
      return [hip, hip + knee, hip + ankle];
    }

    List<Offset> arm((double, double) angles) {
      final (u, e) = angles;
      final elbow = shoulder + Offset(_upperArm * math.sin(u), _upperArm * math.cos(u));
      return [shoulder, elbow, elbow + Offset(_forearm * math.sin(u + e), _forearm * math.cos(u + e))];
    }

    final s = _progress(t, takeoffEnd, landing);
    final steps = math.max(2, (24 * s).round());
    final trail = t >= takeoffEnd && s > 0
        ? [for (var i = 0; i <= steps; i++) _flightHip(s * i / steps)]
        : const <Offset>[];

    final dt = t - landing;
    const sandLife = 0.45;
    final sand = dt < 0 || dt > sandLife
        ? const <({Offset center, double radius, double opacity})>[]
        : [
            for (var i = 0; i < _sandGrains.length; i++)
              (
                center: Offset(
                  landX - 2 + (i - 4) * 1.2 + _sandGrains[i].$1 * dt,
                  127 + _sandGrains[i].$2 * dt + 160 * dt * dt,
                ),
                radius: _sandGrains[i].$3 * 1.4,
                opacity: 1 - dt / sandLife,
              ),
          ];

    final fade = 1 - _progress(t, _fadeOut + 0.1, loopEnd - 0.05);
    return LongJumpFrame(
      legA: leg(pose.legA),
      legB: leg(pose.legB),
      armA: arm(pose.armA),
      armB: arm(pose.armB),
      hip: hip,
      shoulder: shoulder,
      head: hip + up * (_torso + _neck),
      runnerOpacity: math.min(
        _progress(t, loopStart, loopStart + 0.15),
        1 - _progress(t, _fadeOut, _fadeOut + 0.3),
      ),
      boardGlow: t >= takeoffStart - 0.02 && t < takeoffEnd + 0.12,
      trail: trail,
      trailOpacity: 0.85 * (1 - _progress(t, _fadeOut, _fadeOut + 0.4)),
      sand: sand,
      markOpacity: t >= landing ? 0.9 * fade : 0,
    );
  }
}

class _LongJumpPainter extends CustomPainter {
  final LongJumpFrame frame;

  _LongJumpPainter(this.frame);

  static const _near = Color(0xFF1F3B73);
  static const _far = Color(0xFF4A6AA8);

  @override
  void paint(Canvas canvas, Size size) {
    const box = LongJumpScene.viewBox;
    canvas.save();
    canvas.scale(size.width / box.width, size.height / box.height);
    canvas.translate(-box.left, -box.top);

    // Runway, takeoff board, sand pit and the heel mark.
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(152, 128, 60, 5), const Radius.circular(2.5)),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(186, 127, 12, 7), const Radius.circular(1.5)),
      Paint()..color = frame.boardGlow ? const Color(0xFFFFE08A) : Colors.white,
    );
    final pit = RRect.fromRectAndRadius(const Rect.fromLTWH(212, 127.5, 102, 9), const Radius.circular(4.5));
    canvas.drawRRect(pit, Paint()..color = const Color(0xFFF3D9A4));
    canvas.drawRRect(
      pit,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFE0BC78),
    );
    if (frame.markOpacity > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(LongJumpScene.landX, 130.5), width: 16, height: 4),
        Paint()..color = const Color(0xFFD4A95A).withValues(alpha: frame.markOpacity),
      );
    }

    _drawDottedTrail(canvas);

    for (final grain in frame.sand) {
      canvas.drawCircle(
        grain.center,
        grain.radius,
        Paint()..color = const Color(0xFFD9AE5F).withValues(alpha: grain.opacity),
      );
    }

    if (frame.runnerOpacity > 0) {
      // One layer for the whole body, so overlapping limbs fade together without seams.
      final faded = frame.runnerOpacity < 1;
      if (faded) {
        canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: frame.runnerOpacity));
      }
      _drawLimb(canvas, frame.armB, _far, 4.2);
      _drawLimb(canvas, frame.legB, _far, 4.2);
      _drawLimb(canvas, [frame.hip, frame.shoulder], _near, 5);
      _drawLimb(canvas, frame.legA, _near, 4.2);
      _drawLimb(canvas, frame.armA, _near, 4.2);
      canvas.drawCircle(frame.head, 5.4, Paint()..color = _near);
      if (faded) canvas.restore();
    }
    canvas.restore();
  }

  void _drawLimb(Canvas canvas, List<Offset> points, Color color, double width) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  /// Dots every 5 units along the flight path, like the web version's dashed stroke.
  void _drawDottedTrail(Canvas canvas) {
    if (frame.trail.length < 2 || frame.trailOpacity <= 0) return;
    final paint = Paint()..color = Colors.white.withValues(alpha: frame.trailOpacity);
    const spacing = 5.0;
    var untilNext = 0.0;
    for (var i = 1; i < frame.trail.length; i++) {
      final a = frame.trail[i - 1], b = frame.trail[i];
      final length = (b - a).distance;
      var along = untilNext;
      while (along <= length) {
        canvas.drawCircle(Offset.lerp(a, b, along / length)!, 0.8, paint);
        along += spacing;
      }
      untilNext = along - length;
    }
  }

  @override
  bool shouldRepaint(_LongJumpPainter oldDelegate) => oldDelegate.frame != frame;
}
