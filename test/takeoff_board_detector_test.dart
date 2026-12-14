import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_check.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_detector.dart';
import 'package:image/image.dart' as img;

const _red = [200, 40, 40];
const _green = [40, 150, 70];
const _white = [240, 240, 240];

/// A [w]x[h] RGBA frame of [background] with a [white] rectangle.
Uint8List _frame(
  int w,
  int h,
  List<int> background, {
  int left = 0,
  int top = 0,
  int right = -1,
  int bottom = -1,
}) {
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final inBoard = x >= left && x <= right && y >= top && y <= bottom;
      final c = inBoard ? _white : background;
      final i = (y * w + x) * 4;
      rgba[i] = c[0];
      rgba[i + 1] = c[1];
      rgba[i + 2] = c[2];
      rgba[i + 3] = 255;
    }
  }
  return rgba;
}

void main() {
  test('a white board on the red runway is found, with its box', () {
    final d = detectTakeoffBoard(
      _frame(200, 120, _red, left: 60, top: 50, right: 119, bottom: 69),
      200,
      120,
    );
    expect(d.found, isTrue);
    expect([d.left, d.top, d.right, d.bottom], [60, 50, 119, 69]);
    expect(d.areaPx, 60 * 20);
    expect(d.ringRed, 1.0);
  });

  test('a white patch on green (not the runway) is not the board', () {
    final d = detectTakeoffBoard(
      _frame(200, 120, _green, left: 60, top: 50, right: 119, bottom: 69),
      200,
      120,
    );
    expect(d.found, isFalse);
    expect(d.ringRed, 0.0);
  });

  test('too small or too large white blobs are ignored', () {
    final tiny = detectTakeoffBoard(
      _frame(200, 120, _red, left: 60, top: 50, right: 69, bottom: 59), // 100 px
      200,
      120,
    );
    final huge = detectTakeoffBoard(
      _frame(200, 120, _red, left: 10, top: 10, right: 189, bottom: 109), // 18000 px
      200,
      120,
    );
    expect(tiny.found, isFalse);
    expect(huge.found, isFalse);
  });

  test('every check state has a label for the camera badge', () {
    for (final status in TakeoffBoardCheckStatus.values) {
      expect(takeoffBoardBadgeLook(status).$2, isNotEmpty);
    }
  });

  test('a board found on the preview gives its box as fractions of the preview', () {
    const detection = TakeoffBoardDetection(
      found: true,
      width: 1920,
      height: 1080,
      left: 960,
      top: 540,
      right: 1055,
      bottom: 593,
    );
    final check = TakeoffBoardCheck(
      TakeoffBoardCheckStatus.found,
      detection: detection,
      source: TakeoffBoardSource.preview,
    );
    expect(check.previewBox, const Rect.fromLTRB(0.5, 0.5, 0.55, 0.55));
  });

  test('no preview box from the anchor photo (other framing) or when not found', () {
    const detection = TakeoffBoardDetection(
      found: true,
      width: 1920,
      height: 1440,
      left: 960,
      top: 540,
      right: 1055,
      bottom: 593,
    );
    expect(
      const TakeoffBoardCheck(
        TakeoffBoardCheckStatus.found,
        detection: detection,
        source: TakeoffBoardSource.anchorPhoto,
      ).previewBox,
      isNull,
    );
    expect(
      const TakeoffBoardCheck(
        TakeoffBoardCheckStatus.notFound,
        detection: detection,
        source: TakeoffBoardSource.preview,
      ).previewBox,
      isNull,
    );
  });

  test('the badge shows when the board was last checked', () {
    expect(takeoffBoardCheckTime(DateTime(2026, 12, 14, 9, 5, 7)), '09:05:07');
  });

  testWidgets('the board box paints over a preview-sized area', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 640,
          height: 360,
          child: CustomPaint(
            painter: TakeoffBoardBoxPainter(Rect.fromLTRB(0.5, 0.5, 0.55, 0.55)),
            size: Size.infinite,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  // Same answer as the pipeline on real first frames: set BOARD_PARITY_DIR to a folder of
  // <name>.png + <name>.json ({"found": bool, "bbox": [x0, y0, x1, y1] | null}) written by the
  // pipeline's detect_board.
  final parityDir = Platform.environment['BOARD_PARITY_DIR'];
  test(
    'matches the pipeline detector on real frames',
    () {
      final pngs = Directory(
        parityDir!,
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.png'));
      expect(pngs, isNotEmpty);
      for (final png in pngs) {
        final image = img.decodePng(png.readAsBytesSync())!.convert(numChannels: 4);
        final rgba = image.getBytes(order: img.ChannelOrder.rgba);
        final d = detectTakeoffBoard(rgba, image.width, image.height);
        final expected =
            jsonDecode(File(png.path.replaceAll('.png', '.json')).readAsStringSync()) as Map;
        expect(d.found, expected['found'], reason: png.path);
        if (d.found) {
          expect([d.left, d.top, d.right, d.bottom], expected['bbox'], reason: png.path);
        }
      }
    },
    skip: parityDir == null ? 'set BOARD_PARITY_DIR to compare with the pipeline' : false,
  );
}
