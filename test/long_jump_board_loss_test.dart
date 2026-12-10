import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump_result_card.dart';

LongJumpResult _jump({double? toeToLine = 0.185}) => LongJumpResult.fromJson({
  'status': 'jump',
  'flight_time_s': 0.62,
  'distance': {'official_m': 3.25, 'actual_m': 3.435, 'landing_into_pit_m': 1.25, 'board_offset_m': 2.0},
  'takeoff': {'position': 'ON_BOARD', 'foul': false, 'toe_to_line_m': toeToLine, 'line_source': 'board'},
});

Future<void> _pump(WidgetTester tester, LongJumpResult result) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: LongJumpResultView(result: result, showDiagram: false)),
      ),
    ),
  );
}

void main() {
  testWidgets('tapping 踏板損失 shows the official result against the distance from the toe', (tester) async {
    await _pump(tester, _jump());
    await tester.tap(find.text('踏板損失'));
    await tester.pumpAndSettle();

    expect(find.byType(BoardLossDetail), findsOneWidget);
    expect(find.text('3.44 m'), findsOneWidget); // actual, from the toe
    expect(find.text('3.25 m'), findsWidgets); // official, from the line
    expect(find.text('19 cm'), findsOneWidget);

    await tester.tap(find.byTooltip('關閉'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardLossDetail), findsNothing);
  });

  testWidgets('no detail when the loss was not measured', (tester) async {
    await _pump(tester, LongJumpResult.fromJson({
      'status': 'jump',
      'distance': {'official_m': 3.25},
    }));
    await tester.tap(find.text('踏板損失'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardLossDetail), findsNothing);
  });
}
