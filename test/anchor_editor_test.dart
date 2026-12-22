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

  group('points 5 and 6 must be moved to the measured marks', () {
    AnchorEditor tapCorners() {
      final editor = _editor();
      for (final corner in const [
        Offset(20, 20),
        Offset(180, 20),
        Offset(180, 80),
        Offset(20, 80),
      ]) {
        editor
          ..tapDown(corner)
          ..tap(isTouch: false);
      }
      return editor;
    }

    void drag(AnchorEditor editor, Offset from, Offset to) => editor
      ..dragStart(from, isTouch: false)
      ..dragUpdate(to)
      ..dragEnd();

    test('the fourth corner leaves them in the middle, not ready', () {
      final editor = tapCorners();
      expect(editor.isComplete, isTrue);
      expect(editor.isReady, isFalse);
      drag(editor, const Offset(100, 20), const Offset(70, 20));
      expect(editor.isReady, isFalse, reason: 'point 6 is still where the fourth corner left it');
      drag(editor, const Offset(100, 80), const Offset(70, 80));
      expect(editor.isReady, isTrue);
    });

    test('a touch places them with the buttons too', () {
      final editor = tapCorners();
      for (final (point, at) in const [(4, Offset(60, 20)), (5, Offset(60, 80))]) {
        editor
          ..selected = point
          ..tapDown(at)
          ..tap(isTouch: true);
      }
      expect(editor.isReady, isTrue);
    });

    test('anchors set before are ready; four corners alone are not', () {
      expect(
        _editor([..._corners, const Offset(0.3, 0.2), const Offset(0.3, 0.8)]).isReady,
        isTrue,
      );
      expect(_editor(_corners).isReady, isFalse);
      expect(_editor().isReady, isFalse);
    });

    test(
      'moving a corner afterwards keeps them placed; taking the fourth corner back does not',
      () {
        final editor = tapCorners();
        drag(editor, const Offset(100, 20), const Offset(70, 20));
        drag(editor, const Offset(100, 80), const Offset(70, 80));
        drag(editor, const Offset(20, 20), const Offset(24, 24));
        expect(editor.isReady, isTrue);
        editor
          ..undo()
          ..tapDown(const Offset(20, 80))
          ..tap(isTouch: false);
        expect(editor.isComplete, isTrue);
        expect(editor.isReady, isFalse);
      },
    );

    test('on a touch screen the fourth corner chooses 5, and 5 chooses 6', () {
      final editor = _editor()..selected = 0;
      for (final corner in const [
        Offset(20, 20),
        Offset(180, 20),
        Offset(180, 80),
        Offset(20, 80),
      ]) {
        editor
          ..tapDown(corner)
          ..tap(isTouch: true);
      }
      expect(editor.selected, 4, reason: 'a drag must move 5, not the fourth corner');
      expect(editor.isPlaced(4), isFalse);
      editor
        ..dragStart(const Offset(100, 20), isTouch: true)
        ..dragUpdate(const Offset(70, 20))
        ..dragEnd();
      expect(editor.points[3], const Offset(0.1, 0.8), reason: 'the fourth corner stays');
      expect(editor.isPlaced(4), isTrue);
      expect(editor.selected, 5);
      editor
        ..dragStart(const Offset(100, 80), isTouch: true)
        ..dragUpdate(const Offset(70, 80))
        ..dragEnd();
      expect(editor.isReady, isTrue);
    });

    test('5 and 6 count as placed only once moved, each on its own', () {
      final editor = tapCorners();
      expect(
        [for (var i = 0; i < 6; i++) editor.isPlaced(i)],
        [true, true, true, true, false, false],
      );
      drag(editor, const Offset(100, 80), const Offset(70, 80));
      expect([editor.isPlaced(4), editor.isPlaced(5)], [false, true]);
      editor.clear();
      expect(editor.isPlaced(0), isFalse);
    });
  });
}
