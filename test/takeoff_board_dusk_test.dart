import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_detector.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_search.dart';

// RGB measured on 2026-12-22 16:06 (pit camera): the shade turns everything blue. The same scene
// as the pipeline's tests/test_longjump_board_color_corrected.py.
const _sky = [134, 162, 186];
const _wall = [52, 59, 71];
const _grass = [34, 79, 84];
const _runway = [101, 87, 101]; // purple, not red
const _board = [136, 159, 193]; // light blue, not white
const _tarp = [150, 120, 130]; // pinkish grey, too pale to be red until corrected
const _w = 1920, _h = 1080;

/// Pit from x 300 to 900, y 560 to 650; the board beyond its right end, a fold lit like the board
/// inside it.
Uint8List _duskScene({bool board = true}) {
  final rgba = Uint8List(_w * _h * 4);
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      var c = y < 380 ? _sky : (y < 440 ? _wall : _grass);
      if (y >= 560 && y < 650) c = x >= 900 ? _runway : (x >= 300 ? _tarp : c);
      if (y >= 590 && y < 625 && x >= 500 && x < 540) c = _board;
      if (board && y >= 570 && y < 640 && x >= 1100 && x < 1140) c = _board;
      final i = (y * _w + x) * 4;
      rgba[i] = c[0];
      rgba[i + 1] = c[1];
      rgba[i + 2] = c[2];
      rgba[i + 3] = 255;
    }
  }
  return rgba;
}

final _search = TakeoffBoardSearch([
  for (final (x, y) in [(300, 560), (900, 560), (900, 650), (300, 650), (600, 560), (600, 650)])
    Offset(x / _w, y / _h),
], RunningDirection.rightToLeft);

void main() {
  test('a board in dusk shade is a candidate after colour correction', () {
    final d = detectTakeoffBoard(_duskScene(), _w, _h, search: _search);

    expect(d.candidates, hasLength(1));
    final box = d.candidates.single.box;
    expect(box.left * _w, closeTo(1100, .5));
    expect(box.right * _w, closeTo(1140, .5));
    expect(box.top * _h, closeTo(570, .5));
  });

  test('without the colour correction nothing in the frame passes', () {
    final d = detectTakeoffBoard(_duskScene(), _w, _h);

    expect(d.found, isFalse);
    expect(d.candidates, isEmpty);
  });

  test('a fold in the pit is never a candidate', () {
    final d = detectTakeoffBoard(_duskScene(board: false), _w, _h, search: _search);

    expect(d.candidates, isEmpty);
  });

  test('gray world makes the channel means equal', () {
    // means 200, 50, 50: gains 1/2, 2, 2
    final out = grayWorld(Uint8List.fromList([200, 40, 60, 255, 200, 60, 40, 128]));

    expect(out, [100, 80, 120, 255, 100, 120, 80, 128]);
  });
}
