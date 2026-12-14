import 'dart:ui';

import 'package:frontend/entities/running_direction.dart';

/// Extends the calibrated pit's two long edges into the approach. The full white component
/// must fit beyond an end of the pit, so patches that straddle the rim stay out of the list.
class TakeoffBoardSearch {
  const TakeoffBoardSearch(this.anchors, this.runningDirection);

  /// The six image anchors in TL, TR, BR, BL, top-middle, bottom-middle order.
  final List<Offset> anchors;
  final String runningDirection;

  /// Returns whether the pit is on the candidate's left, or null outside the search area.
  bool? pitIsOnLeft(Rect box) {
    if (anchors.length != 6) return null;
    final [tl, tr, br, bl, tm, bm] = anchors;
    final corners = [box.topLeft, box.topRight, box.bottomLeft, box.bottomRight];
    final pitLeft = (tl + bl) / 2;
    final pitRight = (tr + br) / 2;
    final pitWidth = (bm - tm).distance;
    final length = (pitRight - pitLeft).distance;
    if (pitWidth == 0 || length == 0) return null;

    final canBeOnRight = runningDirection != RunningDirection.leftToRight;
    final onRight = canBeOnRight && _beyond(corners, tr, br, pitLeft);
    final canBeOnLeft = runningDirection != RunningDirection.rightToLeft;
    final onLeft = canBeOnLeft && _beyond(corners, tl, bl, pitRight);
    if (!onRight && !onLeft) return null;
    final near = onRight ? pitRight : pitLeft;
    if ((box.center - near).distance > length) return null;

    // Fit the lateral boundaries through the middle anchors with the calibrated end-to-end slopes.
    final margin = pitWidth * 0.15;
    final topLine = tr - tl;
    final bottomLine = br - bl;
    if (topLine.distance == 0 || bottomLine.distance == 0) return null;
    final lateralFit = corners.every(
      (p) =>
          _signedDistance(topLine, p - tm) >= -margin &&
          _signedDistance(bottomLine, p - bm) <= margin,
    );
    return lateralFit ? onRight : null;
  }

  static bool _beyond(List<Offset> points, Offset a, Offset b, Offset inside) {
    final direction = b - a;
    if (direction.distance == 0) return false;
    final interior = _signedDistance(direction, inside - a);
    return points.every((p) => _signedDistance(direction, p - a) * interior < 0);
  }

  static double _signedDistance(Offset direction, Offset delta) =>
      (direction.dx * delta.dy - direction.dy * delta.dx) / direction.distance;
}
