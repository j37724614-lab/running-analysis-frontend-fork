// Marking the anchors with touches, on the two real screens. Both must give the same anchors: the
// jump distance is measured from them.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/anchor/anchor_widgets.dart';
import 'package:frontend/feature/record/record_controller.dart';

import 'helpers/anchor_screens.dart';

const _corners = [Offset(0.2, 0.3), Offset(0.8, 0.3), Offset(0.9, 0.7), Offset(0.1, 0.7)];

// the middle points are not halfway: 0.3 along the top edge, 0.75 along the bottom edge
const _saved = AnchorResult(
  points: [
    AnchorPoint(0.2, 0.3),
    AnchorPoint(0.8, 0.3),
    AnchorPoint(0.9, 0.7),
    AnchorPoint(0.1, 0.7),
    AnchorPoint(0.38, 0.3),
    AnchorPoint(0.7, 0.7),
  ],
  leftToMidDistanceM: 4,
  midToRightDistanceM: 5,
  runwayWidthM: 1.2,
);

void _expectPoints(List<Offset> actual, List<Offset> expected) {
  expect(actual, hasLength(expected.length));
  for (final (i, point) in expected.indexed) {
    expect(actual[i].dx, closeTo(point.dx, 1e-6), reason: 'point ${i + 1} x');
    expect(actual[i].dy, closeTo(point.dy, 1e-6), reason: 'point ${i + 1} y');
  }
}

void _testBothScreens(
  String description,
  Future<void> Function(AnchorScreen screen) body, {
  Set<TargetPlatform> platforms = const {TargetPlatform.iOS, TargetPlatform.linux},
}) {
  for (final create in [UploadAnchorScreen.new, RecordAnchorScreen.new]) {
    testWidgets(
      '${create == UploadAnchorScreen.new ? 'upload' : 'record'}: $description',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final screen = create(tester);
        await body(screen);
      },
      variant: TargetPlatformVariant(platforms),
    );
  }
}

void main() {
  _testBothScreens(
    'four taps, 5 and 6 moved to the marks and the measured sizes give six anchors',
    (screen) async {
      await screen.open();
      final l10n = screen.l10n;
      expect(find.text(l10n.anchorCorner1(l10n.anchorAreaRunway)), findsOneWidget);
      for (final corner in _corners) {
        await screen.tap(corner.dx, corner.dy);
      }
      // 5 and 6 halfway are not the measured marks yet
      expect(find.text(l10n.anchorMoveMiddlePoints), findsOneWidget);
      final confirm = screen.tester.widget<AnchorConfirmButton>(find.byType(AnchorConfirmButton));
      expect(confirm.onPressed, isNull);

      // on a touch screen the fourth corner chooses 5, and 5 chooses 6
      await screen.drag(const Offset(0.5, 0.3), const Offset(0.4, 0.3));
      await screen.drag(const Offset(0.5, 0.7), const Offset(0.6, 0.7));
      expect(find.text(l10n.anchorMoveMiddlePoints), findsNothing);
      final result = (await screen.confirm())!;

      _expectPoints(
        [for (final p in result.points) Offset(p.x, p.y)],
        [..._corners, const Offset(0.4, 0.3), const Offset(0.6, 0.7)],
      );
      expect(result.leftToMidDistanceM, 6.2);
      expect(result.midToRightDistanceM, 3.1);
      expect(result.runwayWidthM, 5.2);
      expect(result.boardOffsetM, isNull);
    },
  );

  _testBothScreens(
    'a middle point slides along its edge and keeps its place on it',
    (screen) async {
      await screen.open(anchors: _saved);
      _expectPoints(screen.points, [for (final p in _saved.points) Offset(p.x, p.y)]);

      await screen.drag(const Offset(0.38, 0.3), const Offset(0.65, 0.45));
      _expectPoints([screen.points[4]], [const Offset(0.65, 0.3)]);
    },
    platforms: const {TargetPlatform.linux},
  );

  _testBothScreens('moving a corner moves the middle points with the edges', (screen) async {
    await screen.open(anchors: _saved);
    await screen.drag(const Offset(0.8, 0.3), const Offset(0.7, 0.4));
    _expectPoints(screen.points, const [
      Offset(0.2, 0.3),
      Offset(0.7, 0.4),
      Offset(0.9, 0.7),
      Offset(0.1, 0.7),
      Offset(0.35, 0.33),
      Offset(0.7, 0.7),
    ]);
  });

  _testBothScreens(
    'a chosen point is placed by a tap or dragged from anywhere',
    (screen) async {
      await screen.open(anchors: _saved);
      await screen.select(3);
      await screen.tap(0.85, 0.8);
      _expectPoints([screen.points[2]], [const Offset(0.85, 0.8)]);
      await screen.drag(const Offset(0.3, 0.5), const Offset(0.35, 0.45));
      _expectPoints([screen.points[2]], [const Offset(0.9, 0.75)]);
    },
    platforms: const {TargetPlatform.iOS},
  );

  _testBothScreens('undo takes back a corner with the middle points, clear everything', (
    screen,
  ) async {
    await screen.open(anchors: _saved);
    await screen.press(screen.l10n.undo);
    _expectPoints(screen.points, _corners.sublist(0, 3));
    await screen.tap(0.15, 0.75);
    expect(screen.points, hasLength(6));
    await screen.press(screen.l10n.clear);
    expect(screen.points, isEmpty);
  });

  _testBothScreens('the magnifier has its cross exactly on the dragged point', (screen) async {
    await screen.open(anchors: _saved);
    await screen.drag(
      const Offset(0.8, 0.3),
      const Offset(0.6, 0.5),
      midway: () async {
        Finder inMagnifier(Type type) =>
            find.descendant(of: find.byType(AnchorMagnifier), matching: find.byType(type));
        final enlarged = screen.tester.getRect(inMagnifier(Image));
        final cross = screen.tester.getCenter(inMagnifier(CustomPaint));
        final point = screen.points[1];
        final enlargedPoint =
            enlarged.topLeft + Offset(point.dx * enlarged.width, point.dy * enlarged.height);
        expect((cross - enlargedPoint).distance, lessThan(0.01));
      },
    );
  });

  testWidgets(
    'record: cancelled changes do not come back when the anchors are opened again',
    (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final screen = RecordAnchorScreen(tester);
      await screen.open(anchors: _saved);
      await screen.drag(const Offset(0.38, 0.3), const Offset(0.74, 0.3));
      await screen.press(screen.l10n.cancel);
      expect(screen.container.read(recordControllerProvider).anchorResult, same(_saved));

      await screen.enterAnchorMode();
      await screen.drag(const Offset(0.8, 0.3), const Offset(0.8, 0.31));
      // still at 0.3 of the edge, as saved; not at 0.9, as before cancelling
      _expectPoints([screen.points[4]], [const Offset(0.38, 0.303)]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
}
