import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/board_loss_detail.dart';
import 'package:frontend/feature/trial_review/widget/trial_result_strip.dart';

LongJumpResult _jump({double? toeToLine = 0.185}) => LongJumpResult.fromJson({
  'status': 'jump',
  'flight_time_s': 0.62,
  'distance': {
    'official_m': 3.25,
    'actual_m': 3.435,
    'landing_into_pit_m': 1.25,
    'board_offset_m': 2.0,
  },
  'takeoff': {
    'position': 'ON_BOARD',
    'foul': false,
    'toe_to_line_m': toeToLine,
    'line_source': 'board',
  },
});

Future<void> _pump(WidgetTester tester, LongJumpResult result) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(child: LongJumpResultStrip(result: result)),
      ),
    ),
  );
}

void main() {
  testWidgets('tapping 踏板損失 shows the official result against the distance from the toe', (
    tester,
  ) async {
    await _pump(tester, _jump());
    await tester.tap(find.text('踏板損失'));
    await tester.pumpAndSettle();

    expect(find.byType(BoardLossDetail), findsOneWidget);
    expect(find.text('3.44 m'), findsOneWidget); // actual, from the toe
    expect(find.text('3.25 m'), findsWidgets); // official, from the line
    expect(
      find.descendant(of: find.byType(BoardLossDetail), matching: find.text('19 cm')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('關閉'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardLossDetail), findsNothing);
  });

  testWidgets('changing the app locale translates result cards and their dialogs', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final locale = ValueNotifier(const Locale('zh'));
    addTearDown(locale.dispose);
    final result = LongJumpResult.fromJson({
      'status': 'jump',
      'flight_time_s': 0.62,
      'distance': {'official_m': 3.25, 'actual_m': 3.435},
      'takeoff': {'position': 'ON_BOARD', 'toe_to_line_m': 0.185},
      'warnings': ['board_partly_covered'],
      'events': {
        'board_contact': {'frame': 10, 'time_s': 0.2},
        'toe_off': {'frame': 17, 'time_s': 0.32},
        'sand_landing': {'frame': 54, 'time_s': 0.94},
      },
      'approach': {
        'stride_lengths_m': [1.7, 1.9, 1.5],
      },
    });
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: locale,
        builder: (context, value, child) => MaterialApp(
          locale: value,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SingleChildScrollView(child: LongJumpResultStrip(result: result)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('正式成績'), findsOneWidget);
    expect(find.text('踏板損失'), findsOneWidget);

    locale.value = const Locale('en');
    await tester.pumpAndSettle();
    expect(find.text('正式成績'), findsNothing);
    expect(find.text('Official distance'), findsOneWidget);
    await tester.tap(find.text('1 item to review'));
    await tester.pumpAndSettle();
    expect(find.textContaining('A take-off aid covers the board'), findsOneWidget);
    expect(find.text('Flight time'), findsOneWidget);
    await tester.ensureVisible(find.text('Board loss'));
    await tester.tap(find.text('Board loss'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardLossDetail), findsOneWidget);
    expect(find.text('Actual distance (from take-off toe)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no detail when the loss was not measured', (tester) async {
    await _pump(
      tester,
      LongJumpResult.fromJson({
        'status': 'jump',
        'distance': {'official_m': 3.25},
      }),
    );
    await tester.tap(find.text('踏板損失'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardLossDetail), findsNothing);
  });
}
