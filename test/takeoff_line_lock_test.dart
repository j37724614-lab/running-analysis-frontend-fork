import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/entities/takeoff_board_line.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room_readiness.dart';
import 'package:frontend/feature/record/start_take.dart';
import 'package:frontend/feature/record/widget/anchor_distance_dialog.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

import 'helpers/fake_record_channel.dart';

AnchorResult _pit({double first = 0.15}) => AnchorResult(
  points: [
    AnchorPoint(first, 0.51),
    const AnchorPoint(0.48, 0.52),
    const AnchorPoint(0.45, 0.61),
    const AnchorPoint(0.003, 0.57),
    const AnchorPoint(0.35, 0.52),
    const AnchorPoint(0.31, 0.59),
  ],
  leftToMidDistanceM: 6.2,
  midToRightDistanceM: 3.1,
  runwayWidthM: 5.2,
);

class _CountingStarts extends Fake implements RecordController {
  int starts = 0;

  @override
  void startRecording() => starts++;
}

const _line = TakeoffBoardLine(Offset(0.57, 0.55), Offset(0.58, 0.57), isManual: false);

/// A zh app with one button, [onPressed], labelled [label].
Widget _app(String label, void Function(BuildContext) onPressed) => MaterialApp(
  locale: const Locale('zh'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => TextButton(onPressed: () => onPressed(context), child: Text(label)),
  ),
);

/// What the server holds in room 123 for this phone (camera 2 of 2) and the host.
Map<String, dynamic> _members({bool? locked, required bool longJump}) => {
  'isLongJump': longJump,
  'members': [
    {'id': 'host', 'cameraIndex': null, 'isMaster': true, 'isReady': true},
    {
      'id': 'cam',
      'cameraIndex': 1,
      'isMaster': false,
      'isReady': false,
      'takeoffLineLocked': locked,
    },
  ],
};

/// Joins room 123 as camera 2 of 2, the pit camera of a long jump.
RecordHarness _pitCamera(FakeAsync async) {
  final h = RecordHarness();
  h.joinAsCamera(async);
  h.roomStatus(extra: {'isLongJump': true});
  async.flushMicrotasks();
  return h;
}

void main() {
  group('the pit camera keeps its locked take-off line', () {
    test('when its anchors are confirmed again unchanged after a move', () {
      fakeAsync((async) {
        final h = _pitCamera(async);
        h.controller.setAnchor(_pit());
        h.controller.setTakeoffBoardLine(_line);

        h.controller.invalidateCameraCalibration(); // the phone was moved
        h.controller.setAnchor(_pit()); // the same six points, confirmed again

        expect(h.state.anchorResult!.takeoffLine, same(_line));
        h.container.dispose();
      });
    });

    test('but not when the anchors were placed again somewhere else', () {
      fakeAsync((async) {
        final h = _pitCamera(async);
        h.controller.setAnchor(_pit());
        h.controller.setTakeoffBoardLine(_line);

        h.controller.invalidateCameraCalibration();
        h.controller.setAnchor(_pit(first: 0.2));

        expect(h.state.anchorResult!.takeoffLine, isNull);
        h.container.dispose();
      });
    });

    test('but not after searching again while unlocked either', () {
      fakeAsync((async) {
        final h = _pitCamera(async);
        h.controller.setAnchor(_pit());
        h.controller.setTakeoffBoardLine(_line);
        h.controller.setAnchor(_pit(first: 0.2)); // placed elsewhere: no line
        h.controller.setTakeoffBoardLine(null); // search again, not locked now

        h.controller.setAnchor(_pit());

        expect(h.state.anchorResult!.takeoffLine, isNull);
        h.container.dispose();
      });
    });

    test('but not after its user asked to search again', () {
      fakeAsync((async) {
        final h = _pitCamera(async);
        h.controller.setAnchor(_pit());
        h.controller.setTakeoffBoardLine(_line);
        h.controller.setTakeoffBoardLine(null); // search again

        h.controller.invalidateCameraCalibration();
        h.controller.setAnchor(_pit());

        expect(h.state.anchorResult!.takeoffLine, isNull);
        h.container.dispose();
      });
    });
  });

  group('the room learns whether the pit camera locked its take-off line', () {
    test('the pit camera reports it', () {
      fakeAsync((async) {
        final h = _pitCamera(async);
        h.controller.setAnchor(_pit());
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').last, {'locked': false});

        h.controller.setTakeoffBoardLine(_line);
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').last, {'locked': true});

        h.controller.invalidateCameraCalibration();
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').last, {'locked': false});
        h.container.dispose();
      });
    });

    test('a phone that joins with its anchors already set reports at once', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.controller.setAnchor(_pit()); // anchors stay on the phone between rooms
        h.joinAsCamera(async);
        h.roomStatus(extra: {'isLongJump': true});
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').last, {'locked': false});
        h.container.dispose();
      });
    });

    test('a phone that stops being the pit camera takes back what it said', () {
      fakeAsync((async) {
        final h = _pitCamera(async);
        h.controller.setAnchor(_pit());
        async.flushMicrotasks();
        // the host turned long jump off; the server still holds "not locked"
        h.roomStatus(extra: _members(locked: false, longJump: false));
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').last, {'locked': null});
        h.container.dispose();
      });
    });

    test('a runway camera does not', () {
      fakeAsync((async) {
        final h = RecordHarness();
        h.joinAsCamera(async); // camera 2 of 2, but not a long jump
        h.controller.setAnchor(_pit());
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock'), isEmpty);
        h.container.dispose();
      });
    });

    test('the host finds the pit camera without a locked line', () {
      RecordState room(bool? locked, {bool longJump = true}) => RecordState(
        expectedCameraCount: 2,
        isLongJump: longJump,
        members: [
          RecordMember(id: 'a', cameraIndex: 0),
          RecordMember(id: 'b', cameraIndex: 1, takeoffLineLocked: locked),
        ],
      );
      expect(RoomReadiness(room(false)).pitCameraWithoutTakeoffLine, 1);
      expect(RoomReadiness(room(true)).pitCameraWithoutTakeoffLine, isNull);
      // an older app says nothing: no warning
      expect(RoomReadiness(room(null)).pitCameraWithoutTakeoffLine, isNull);
      expect(RoomReadiness(room(false, longJump: false)).pitCameraWithoutTakeoffLine, isNull);
      // a runway camera that still says "not locked" from before is not the pit camera
      final runway = RecordState(
        expectedCameraCount: 2,
        isLongJump: true,
        members: [RecordMember(id: 'a', cameraIndex: 0, takeoffLineLocked: false)],
      );
      expect(RoomReadiness(runway).pitCameraWithoutTakeoffLine, isNull);
    });

    test('a member says whether its line is locked', () {
      final member = RecordMember.fromJson({
        'id': 'b',
        'cameraIndex': 1,
        'takeoffLineLocked': false,
      });
      expect(member.takeoffLineLocked, isFalse);
      expect(RecordMember.fromJson({'id': 'b'}).takeoffLineLocked, isNull);
    });

    test('the pit camera says it again when the server lost it', () {
      fakeAsync((async) {
        final h = _pitCamera(async);
        h.controller.setAnchor(_pit());
        async.flushMicrotasks();
        final sent = h.channel.sentData('takeoffLineLock').length;
        // the server holds nothing for it (cleared by a position change, or lost on a reconnect)
        h.roomStatus(extra: _members(longJump: true));
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').length, sent + 1);
        expect(h.channel.sentData('takeoffLineLock').last, {'locked': false});

        // once the server holds it, a room status sends nothing more
        h.roomStatus(extra: _members(locked: false, longJump: true));
        async.flushMicrotasks();
        expect(h.channel.sentData('takeoffLineLock').length, sent + 1);
        h.container.dispose();
      });
    });
  });

  group('the pit size', () {
    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          'open',
          (context) =>
              showAnchorDistanceDialog(context: context, previous: null, isPitCamera: true),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> fill(WidgetTester tester, List<String> values) async {
      final fields = find.byType(TextFormField);
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(fields.at(i), values[i]);
      }
      await tester.tap(find.byType(ElevatedButton).last);
      await tester.pumpAndSettle();
    }

    testWidgets('starts empty, not at the runway\'s 10 m', (tester) async {
      await open(tester);
      final fields = tester.widgetList<TextFormField>(find.byType(TextFormField)).toList();
      expect(fields[0].controller!.text, isEmpty);
      expect(fields[1].controller!.text, isEmpty);
    });

    testWidgets('of 62 + 3.1 m is refused', (tester) async {
      await open(tester);
      await fill(tester, ['62', '3.1', '5.2']);
      expect(find.textContaining('沙坑全長 65.1 m'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('of 10 + 10 m is refused', (tester) async {
      await open(tester);
      await fill(tester, ['10', '10', '5.2']);
      expect(find.textContaining('沙坑全長 20 m'), findsOneWidget);
    });

    testWidgets('of 6.2 + 3.1 m is taken', (tester) async {
      await open(tester);
      await fill(tester, ['6.2', '3.1', '5.2']);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('the host is asked before a take without a locked line', () {
    RecordState host(bool? locked) => RecordState(
      roomId: 'ROOM',
      expectedCameraCount: 2,
      isLongJump: true,
      runnerId: 'runner',
      members: [
        RecordMember(id: 'h', isMaster: true, isReady: true),
        RecordMember(id: 'a', cameraIndex: 0, isReady: true),
        RecordMember(id: 'b', cameraIndex: 1, isReady: true, takeoffLineLocked: locked),
      ],
    );

    Future<_CountingStarts> pressStart(WidgetTester tester, RecordState state) async {
      final controller = _CountingStarts();
      await tester.pumpWidget(
        _app(
          'start',
          (context) => startTakeIfReady(
            context,
            state: state,
            controller: controller,
            noRunnerNotice: 'no runner',
            notConnectedNotice: (_, _) => 'not connected',
          ),
        ),
      );
      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();
      return controller;
    }

    testWidgets('and goes back to lock it', (tester) async {
      final controller = await pressStart(tester, host(false));
      expect(find.text('沙坑機還沒鎖定起跳線'), findsOneWidget);
      await tester.tap(find.text('先去鎖定'));
      await tester.pumpAndSettle();
      expect(controller.starts, 0);
    });

    testWidgets('or starts anyway', (tester) async {
      final controller = await pressStart(tester, host(false));
      await tester.tap(find.text('仍要開始'));
      await tester.pumpAndSettle();
      expect(controller.starts, 1);
    });

    testWidgets('a locked line starts at once', (tester) async {
      final controller = await pressStart(tester, host(true));
      expect(find.text('沙坑機還沒鎖定起跳線'), findsNothing);
      expect(controller.starts, 1);
    });
  });
}
