import 'dart:collection';
import 'dart:ui';

/// Placing and moving the six anchors on a picture, the same for the upload dialog and the
/// recording screen. Points are normalised (0–1); touches come in picture pixels.
///
/// The user places the four corners: 1 top left, 2 top right, 3 bottom right, 4 bottom left. Points
/// 5 and 6 then appear halfway along the top and the bottom edge. They stay on their edge: they
/// slide along it, and keep their place on it when a corner moves. The distances are measured to
/// marks on the ground, so 5 and 6 have to be moved onto those marks before the points are ready.
class AnchorEditor {
  AnchorEditor({required this.grabRadius});

  /// How close to a point, in pixels, a touch takes hold of it.
  final double grabRadius;

  /// The picture's size on the screen; the layout sets it.
  Size pictureSize = const Size(1, 1);

  final List<Offset> _points = [];
  late final List<Offset> points = UnmodifiableListView(_points);

  // Where points 5 and 6 are along their edges: 0 at the left end, 1 at the right end.
  double _topRatio = 0.5;
  double _bottomRatio = 0.5;

  // Whether points 5 and 6 were moved since they appeared halfway.
  bool _topPlaced = false;
  bool _bottomPlaced = false;

  /// On a touch screen: the point chosen with its button. The next tap or drag moves it, from
  /// anywhere on the picture.
  int? selected;

  int? _dragged;
  Offset _dragTouch = Offset.zero;
  Offset _dragOrigin = Offset.zero;
  Offset? _tapPosition;

  /// The point being dragged.
  int? get dragged => _dragged;

  /// All six points are placed.
  bool get isComplete => _points.length == 6;

  /// Point [index] (0-5) is where the user put it: a corner once tapped, 5 and 6 once moved off the
  /// middle onto the measured marks. Anchors loaded with all six points were placed before.
  bool isPlaced(int index) => switch (index) {
    4 => isComplete && _topPlaced,
    5 => isComplete && _bottomPlaced,
    _ => index < _points.length,
  };

  /// All six points are placed.
  bool get isReady => isPlaced(4) && isPlaced(5);

  /// Starts from anchors set before, or from the four corners alone.
  void load(Iterable<Offset> anchors) {
    _points
      ..clear()
      ..addAll(anchors);
    if (_points.length == 4) {
      _addMiddlePoints();
    } else if (_points.length == 6) {
      _topRatio = _ratioOnEdge(_points[0], _points[1], _points[4]);
      _bottomRatio = _ratioOnEdge(_points[3], _points[2], _points[5]);
      _topPlaced = true;
      _bottomPlaced = true;
    }
  }

  void undo() {
    if (_points.isEmpty) return;
    // the middle points came with the fourth corner, so they go with it
    if (isComplete) {
      _topPlaced = false;
      _bottomPlaced = false;
    }
    _points.length = isComplete ? 3 : _points.length - 1;
    selected = _points.length;
  }

  void clear() {
    _points.clear();
    _topPlaced = false;
    _bottomPlaced = false;
    selected = 0;
  }

  void tapDown(Offset position) => _tapPosition = _normalise(position);

  void tap({required bool isTouch}) {
    final position = _tapPosition;
    _tapPosition = null;
    if (position == null) return;
    final chosen = selected;
    if (isTouch && chosen != null) {
      _move(chosen, position);
      _chooseNext(after: chosen);
    } else if (!isComplete && _nearest(position) == null) {
      _move(_points.length, position);
    }
  }

  void dragStart(Offset position, {required bool isTouch}) {
    final touch = _normalise(position);
    var index = isTouch ? selected : null;
    if (index == null) {
      index = _nearest(touch);
      if (index == null) return;
      if (isTouch) selected = index;
    } else if (index >= _points.length) {
      _move(index, touch);
      if (index >= _points.length) return; // 5 and 6 cannot be placed before the corners
    }
    _dragged = index;
    _dragTouch = touch;
    _dragOrigin = _points[index];
  }

  void dragUpdate(Offset position) {
    final index = _dragged;
    if (index == null) return;
    final moved = _dragOrigin + (_normalise(position) - _dragTouch);
    _move(index, Offset(moved.dx.clamp(0.0, 1.0), moved.dy.clamp(0.0, 1.0)));
  }

  void dragEnd() {
    if (_dragged case final index?) _chooseNext(after: index);
    _dragged = null;
  }

  /// On a touch screen the next touch moves the chosen point. After a point is placed, choose the
  /// next one still to place: otherwise the fourth corner stays chosen, and dragging point 5 moves it.
  void _chooseNext({required int after}) {
    if (_points.length < 4) {
      selected = _points.length;
    } else if (after >= 3 && !isPlaced(4)) {
      selected = 4;
    } else if (after >= 3 && !isPlaced(5)) {
      selected = 5;
    }
  }

  Offset _normalise(Offset position) => Offset(
    (position.dx / pictureSize.width).clamp(0.0, 1.0),
    (position.dy / pictureSize.height).clamp(0.0, 1.0),
  );

  int? _nearest(Offset position) {
    int? nearest;
    var shortest = grabRadius * grabRadius;
    for (final (i, point) in _points.indexed) {
      final dx = (position.dx - point.dx) * pictureSize.width;
      final dy = (position.dy - point.dy) * pictureSize.height;
      final squared = dx * dx + dy * dy;
      if (squared < shortest) {
        shortest = squared;
        nearest = i;
      }
    }
    return nearest;
  }

  void _move(int index, Offset position) {
    if (index < 4) {
      if (index < _points.length) {
        _points[index] = position;
      } else {
        // corners skipped with the buttons start at the same place
        while (_points.length <= index) {
          _points.add(position);
        }
      }
      if (_points.length == 4) {
        _addMiddlePoints();
      } else if (isComplete) {
        _points[4] = _points[0] + (_points[1] - _points[0]) * _topRatio;
        _points[5] = _points[3] + (_points[2] - _points[3]) * _bottomRatio;
      }
    } else if (isComplete && index == 4) {
      _topRatio = _ratioOnEdge(_points[0], _points[1], position);
      _points[4] = _points[0] + (_points[1] - _points[0]) * _topRatio;
      _topPlaced = true;
    } else if (isComplete && index == 5) {
      _bottomRatio = _ratioOnEdge(_points[3], _points[2], position);
      _points[5] = _points[3] + (_points[2] - _points[3]) * _bottomRatio;
      _bottomPlaced = true;
    }
  }

  void _addMiddlePoints() {
    _points
      ..add((_points[0] + _points[1]) / 2)
      ..add((_points[2] + _points[3]) / 2);
    _topRatio = 0.5;
    _bottomRatio = 0.5;
    _topPlaced = false;
    _bottomPlaced = false;
  }

  /// The place on the edge nearest to [position], as a ratio of the edge.
  static double _ratioOnEdge(Offset start, Offset end, Offset position) {
    final edge = end - start;
    final length2 = edge.distanceSquared;
    if (length2 == 0) return 0.5;
    final along = position - start;
    return ((along.dx * edge.dx + along.dy * edge.dy) / length2).clamp(0.0, 1.0);
  }
}
