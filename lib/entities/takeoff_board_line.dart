import 'dart:ui';

/// The pit-side edge of the board, in fractions of the recorded camera image.
class TakeoffBoardLine {
  const TakeoffBoardLine(this.first, this.second, {required this.isManual});

  final Offset first;
  final Offset second;
  final bool isManual;

  Map<String, dynamic> toJson() => {
    'points': [
      for (final point in [first, second]) {'x': point.dx, 'y': point.dy},
    ],
    'source': isManual ? 'manual' : 'candidate',
  };

  static TakeoffBoardLine? fromJson(Object? json) {
    if (json is! Map) return null;
    final points = json['points'];
    if (points is! List || points.length != 2) return null;
    final first = _pointFromJson(points[0]);
    final second = _pointFromJson(points[1]);
    if (first == null || second == null || first.dy == second.dy) return null;
    return TakeoffBoardLine(first, second, isManual: json['source'] == 'manual');
  }

  static Offset? _pointFromJson(Object? point) {
    if (point is! Map) return null;
    final x = point['x'];
    final y = point['y'];
    if (x is! num || y is! num || !x.isFinite || !y.isFinite || x < 0 || x > 1 || y < 0 || y > 1) {
      return null;
    }
    return Offset(x.toDouble(), y.toDouble());
  }
}
