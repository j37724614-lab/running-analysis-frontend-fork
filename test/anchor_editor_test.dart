import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/anchor/anchor_editor.dart';

const _corners = [Offset(0.1, 0.2), Offset(0.9, 0.2), Offset(0.9, 0.8), Offset(0.1, 0.8)];

AnchorEditor _editor([List<Offset> points = const []]) => AnchorEditor(grabRadius: 10)
  ..pictureSize = const Size(200, 100)
  ..load(points);

void main() {
  test('anchors of four corners get the middle points', () {
    final editor = _editor(_corners);
    expect(editor.isComplete, isTrue);
    expect(editor.points.sublist(4), const [Offset(0.5, 0.2), Offset(0.5, 0.8)]);
  });

  test('a touch takes hold of the nearest point within the radius', () {
    final editor = _editor(_corners);
    editor.dragStart(const Offset(31, 20), isTouch: false); // 11 px right of point 1
    expect(editor.dragged, isNull);
    editor.dragStart(const Offset(29, 20), isTouch: false);
    expect(editor.dragged, 0);
    expect(editor.selected, isNull);
    editor
      ..dragEnd()
      ..dragStart(const Offset(29, 20), isTouch: true);
    expect(editor.selected, 0);
  });

  test('a dragged point keeps its distance to the finger and stays in the picture', () {
    final editor = _editor(_corners)..dragStart(const Offset(24, 20), isTouch: false);
    editor.dragUpdate(const Offset(44, 30));
    expect(editor.points[0].dx, closeTo(0.2, 1e-9));
    expect(editor.points[0].dy, closeTo(0.3, 1e-9));
    editor.dragUpdate(const Offset(-500, -500));
    expect(editor.points[0], Offset.zero);
  });

  test('a middle point stops at the corners, also when both are at the same place', () {
    final editor = _editor(_corners)..dragStart(const Offset(100, 20), isTouch: false);
    editor.dragUpdate(const Offset(199, 60));
    expect(editor.points[4], _corners[1]);

    final flat =
        _editor(const [Offset(0.5, 0.5), Offset(0.5, 0.5), Offset(0.9, 0.8), Offset(0.1, 0.8)])
          ..selected = 4
          ..dragStart(const Offset(10, 10), isTouch: true)
          ..dragUpdate(const Offset(150, 90));
    expect(flat.points[4], const Offset(0.5, 0.5));
  });

  test('a tap does nothing once all points are placed, or on top of a point', () {
    final editor = _editor(const [Offset(0.1, 0.2)])
      ..tapDown(const Offset(22, 20))
      ..tap(isTouch: false);
    expect(editor.points, hasLength(1));
    final complete = _editor(_corners)
      ..tapDown(const Offset(60, 50))
      ..tap(isTouch: false);
    expect(complete.points.sublist(0, 4), _corners);
  });

  test('points 5 and 6 cannot be placed before the corners', () {
    final editor = _editor(const [Offset(0.1, 0.2)])
      ..selected = 4
      ..dragStart(const Offset(60, 50), isTouch: true);
    expect(editor.dragged, isNull);
    expect(editor.points, hasLength(1));
  });

  test('undo on an empty picture is harmless', () {
    final editor = _editor()..undo();
    expect(editor.points, isEmpty);
  });
}
