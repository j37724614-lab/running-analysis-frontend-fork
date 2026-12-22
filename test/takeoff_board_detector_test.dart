import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_search.dart';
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

const _anchors = AnchorResult(
  points: [
    AnchorPoint(.15, .25),
    AnchorPoint(.50, .25),
    AnchorPoint(.50, .75),
    AnchorPoint(.15, .75),
    AnchorPoint(.325, .25),
    AnchorPoint(.325, .75),
  ],
  leftToMidDistanceM: 3,
  midToRightDistanceM: 3,
  runwayWidthM: 3,
);

final _pitCameraWithAnchors = RecordState(
  roomId: 'ROOM',
  myCameraIndex: 0,
  expectedCameraCount: 1,
  isLongJump: true,
  status: RecordStatus.ready,
  anchorResult: _anchors,
);

class _TestRecordController extends RecordController {
  @override
  void updateReadyStatus(bool isReady) {}

  _TestRecordController(super.ref, RecordState initial) {
    state = initial;
  }
}

Future<(ProviderContainer, GlobalKey, WidgetRef)> _preview(
  WidgetTester tester, {
  bool boards = false,
  RecordState? state,
}) async {
  final key = GlobalKey();
  final container = ProviderContainer(
    overrides: [
      recordControllerProvider.overrideWith(
        (ref) => _TestRecordController(ref, state ?? _pitCameraWithAnchors),
      ),
    ],
  );
  addTearDown(container.dispose);
  late WidgetRef ref;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Center(
          child: SizedBox(
            width: 480,
            height: 240,
            child: Consumer(
              builder: (context, consumerRef, _) {
                ref = consumerRef;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      key: key,
                      child: ColoredBox(
                        color: const Color(0xffc82828),
                        child: Stack(
                          children: [
                            if (boards) ...[
                              for (final x in [135.0, 265.0, 317.0])
                                Positioned(
                                  left: x,
                                  top: 100,
                                  width: 9,
                                  height: 20,
                                  child: const ColoredBox(color: Colors.white),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const TakeoffBoardBoxOverlay(),
                    Positioned(left: 0, top: 0, child: TakeoffBoardBadge(previewKey: key)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
  return (container, key, ref);
}

Future<void> _check(WidgetTester tester, WidgetRef ref, GlobalKey key) async {
  await tester.runAsync(() => checkTakeoffBoardOnPreview(ref, key));
  await tester.pump();
}

TakeoffBoardOverlayPainter? _overlay(WidgetTester tester) {
  final paints = tester.widgetList<CustomPaint>(
    find.descendant(of: find.byType(TakeoffBoardBoxOverlay), matching: find.byType(CustomPaint)),
  );
  return paints.map((p) => p.painter).whereType<TakeoffBoardOverlayPainter>().firstOrNull;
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

  test('the six anchors reject pit-edge and inside-pit components', () {
    final search = TakeoffBoardSearch([
      for (final p in _anchors.points) Offset(p.x, p.y),
    ], RunningDirection.rightToLeft);
    expect(search.pitIsOnLeft(const Rect.fromLTRB(.63, .45, .64, .55)), isTrue);
    expect(search.pitIsOnLeft(const Rect.fromLTRB(.49, .45, .52, .55)), isNull);
    expect(search.pitIsOnLeft(const Rect.fromLTRB(.31, .45, .35, .55)), isNull);
    expect(search.pitIsOnLeft(const Rect.fromLTRB(.06, .45, .10, .55)), isNull);
  });

  // Before any anchor, both long-jump cameras say whether the white board is in view.
  final beforeAnchors = {
    'the pit camera': RecordState(
      roomId: 'ROOM',
      myCameraIndex: 1,
      expectedCameraCount: 2,
      isLongJump: true,
      status: RecordStatus.ready,
    ),
    'the runway camera': RecordState(
      roomId: 'ROOM',
      myCameraIndex: 0,
      expectedCameraCount: 2,
      isLongJump: true,
      status: RecordStatus.ready,
    ),
  };
  for (final MapEntry(key: camera, value: state) in beforeAnchors.entries) {
    testWidgets('$camera says it sees the white board before any anchor is set', (tester) async {
      final (_, key, ref) = await _preview(tester, boards: true, state: state);
      expect(find.text('正在找踏板'), findsOneWidget);
      await _check(tester, ref, key);
      expect(find.text('看得到白色踏板'), findsOneWidget);
      // the green box sits on one of the three white patches
      final left = _overlay(tester)!.sighted!.left * 480;
      expect([135, 265, 317].any((x) => (left - x).abs() < 3), isTrue, reason: 'left $left');
    });

    testWidgets('$camera says when the white board is not in view', (tester) async {
      final (_, key, ref) = await _preview(tester, state: state);
      await _check(tester, ref, key);
      expect(find.text('看不到白色踏板，請讓踏板入鏡'), findsOneWidget);
      expect(_overlay(tester)?.sighted, isNull);
    });
  }

  testWidgets('the runway camera keeps saying so once its anchors are set', (tester) async {
    final runway = beforeAnchors['the runway camera']!.copyWith(anchorResult: _anchors);
    final (_, key, ref) = await _preview(tester, boards: true, state: runway);
    await _check(tester, ref, key);
    expect(find.text('看得到白色踏板'), findsOneWidget);
  });

  final noCheck = {
    'outside a long-jump room': beforeAnchors['the pit camera']!.copyWith(isLongJump: false),
    'during a take': beforeAnchors['the runway camera']!.copyWith(status: RecordStatus.recording),
  };
  for (final MapEntry(key: situation, value: state) in noCheck.entries) {
    testWidgets('no board check $situation', (tester) async {
      final (_, key, ref) = await _preview(tester, boards: true, state: state);
      await _check(tester, ref, key);
      expect(find.textContaining('踏板'), findsNothing);
      expect(_overlay(tester)?.sighted, isNull);
    });
  }

  testWidgets('two yellow candidates can be selected with a single tap', (tester) async {
    final (container, key, ref) = await _preview(tester, boards: true);
    await _check(tester, ref, key);
    expect(find.text('點一下正確的踏板（2 個黃框）・不選會自動判斷'), findsOneWidget);
    final start = tester.getTopLeft(find.byKey(key));
    await tester.tapAt(start + const Offset(321, 110));
    await tester.pump();
    final chosen = container.read(recordControllerProvider).anchorResult!.takeoffLine!;
    expect(chosen.first.dx, closeTo(317 / 480, .005));
    expect(chosen.isManual, isFalse);
    expect(find.text('起跳線已鎖定'), findsOneWidget);
    await tester.runAsync(() => checkTakeoffBoardOnPreview(ref, key));
    expect(container.read(recordControllerProvider).anchorResult!.takeoffLine, same(chosen));
  });

  testWidgets('manual taps lock the edge and the queue preserves both points', (tester) async {
    final (container, key, ref) = await _preview(tester);
    await _check(tester, ref, key);
    expect(find.text('沒找到踏板・不選會自動判斷'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('手動選板'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    final image = find.byKey(const ValueKey('manual-board-image'));
    final start = tester.getTopLeft(image);
    final size = tester.getSize(image);
    final first = start + Offset(size.width * .6, size.height * .4);
    final second = start + Offset(size.width * .64, size.height * .5);
    await tester.tapAt(first);
    await tester.pump();
    expect(find.text('點同一條邊的另一端'), findsOneWidget);
    await tester.tapAt(first);
    await tester.pump();
    expect(container.read(recordControllerProvider).anchorResult!.takeoffLine, isNull);
    await tester.tapAt(second);
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    final anchors = container.read(recordControllerProvider).anchorResult!;
    expect(anchors.takeoffLine!.first.dx, closeTo(.6, .001));
    expect(anchors.takeoffLine!.first.dy, closeTo(.4, .001));
    expect(anchors.takeoffLine!.second.dx, closeTo(.64, .001));
    expect(anchors.takeoffLine!.second.dy, closeTo(.5, .001));
    expect(anchors.takeoffLine!.isManual, isTrue);
    final snapshot = RecordingSnapshot(
      recordedAt: DateTime(2026),
      cameraIndex: 0,
      cameraCount: 1,
      fps: 60,
      note: '',
      isLongJump: true,
      anchors: anchors,
    );
    final restored = RecordingSnapshot.fromJson(snapshot.toJson());
    expect(restored.anchors!.toJson()['takeoffLine'], anchors.takeoffLine!.toJson());
    container.read(recordControllerProvider.notifier).invalidateCameraCalibration();
    await tester.pump();
    expect(find.text('起跳線已鎖定'), findsNothing);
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
        if (expected['anchors'] case final List<dynamic> anchors) {
          final search = TakeoffBoardSearch([
            for (final point in anchors)
              Offset((point[0] as num).toDouble(), (point[1] as num).toDouble()),
          ], RunningDirection.rightToLeft);
          final candidates = detectTakeoffBoard(
            rgba,
            image.width,
            image.height,
            search: search,
          ).candidates;
          if (expected['pit_side_detected'] == true) {
            expect(candidates, hasLength(1), reason: png.path);
            expect(candidates.single.box.center.dx, closeTo(1108 / 1920, .007), reason: png.path);
          } else {
            expect(candidates, isEmpty, reason: png.path);
          }
        }
      }
    },
    skip: parityDir == null ? 'set BOARD_PARITY_DIR to compare with the pipeline' : false,
  );
}
