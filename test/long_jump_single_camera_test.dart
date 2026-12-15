import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump_result_card.dart';

const _note = '單機拍攝無法量測助跑速度與步幅，請加一台助跑機。';
const _blank = {'unavailable_reason': 'single_camera', 'speed_mps': null, 'stride_lengths_m': []};
const _measured = {
  'speed_mps': 8.46,
  'stride_lengths_m': [2.1, 2.2, 2.0],
};

Map<String, dynamic> _jump(Map<String, Object?> approach) => {
  'status': 'jump',
  'flight_time_s': 0.62,
  'distance': {'official_m': 5.63, 'actual_m': 5.7},
  'approach': approach,
};

Map<String, dynamic> _noTakeoff(Map<String, Object?> failure) => {
  'status': 'no_takeoff',
  'failure': {'longest_airborne_s': 0.14, 'required_airborne_s': 0.3, ...failure},
};

Future<void> _pump(WidgetTester tester, Map<String, dynamic> json, double width) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: LongJumpResultView(result: LongJumpResult.fromJson(json), showDiagram: false),
        ),
      ),
    ),
  );
}

void main() {
  for (final width in [400.0, 800.0]) {
    testWidgets('one camera: the jump keeps its distance and says why there is no speed ($width)', (tester) async {
      await _pump(tester, _jump(_blank), width);

      expect(find.text('5.63'), findsOneWidget);
      expect(find.text('騰空時間'), findsWidgets);
      expect(find.text('助跑速度'), findsNothing);
      expect(find.text(_note), findsOneWidget);
    });

    testWidgets('one camera: an attempt without a take-off says it too ($width)', (tester) async {
      await _pump(tester, _noTakeoff(_blank), width);

      expect(find.text('助跑速度'), findsNothing);
      expect(find.text(_note), findsOneWidget);
    });
  }

  testWidgets('with a runway camera the speed stays', (tester) async {
    await _pump(tester, _jump(_measured), 800);
    expect(find.text('助跑速度'), findsOneWidget);
    expect(find.text('8.46'), findsOneWidget);
    expect(find.text(_note), findsNothing);

    await _pump(tester, _noTakeoff({'approach_speed_mps': 7.5}), 800);
    expect(find.text('助跑速度'), findsOneWidget);
    expect(find.text('7.50'), findsOneWidget);
    expect(find.text(_note), findsNothing);
  });
}
