import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/entities/knee_angles.dart';
import 'package:frontend/entities/step_data.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/knee_angles_card.dart';
import 'package:frontend/feature/trial_review/widget/metrics_panel.dart';
import 'package:frontend/feature/trial_review/widget/multi_trial_step_length_chart.dart';
import 'package:frontend/feature/trial_review/widget/step_length_frequency_chart.dart';
import 'package:frontend/feature/trial_review/widget/step_lateral_path_chart.dart';
import 'package:frontend/feature/trial_review/widget/trial_video_controller.dart';

void main() {
  testWidgets('knee angle values stay inside each step on a narrow screen', (tester) async {
    const touchdowns = [127, 159, 139, 150];
    const minimums = [117, 146, 114, 135];
    final data = KneeAngles.fromJson({
      'steps': [
        for (var i = 0; i < kneeSlots; i++)
          {
            'foot': i.isEven ? 'left' : 'right',
            'valid': true,
            'kneeTouchdownDeg': touchdowns[i],
            'kneeMinDeg': minimums[i],
            'kneeFlexionDeg': touchdowns[i] - minimums[i],
            if (i == 1) 'flags': ['check'],
          },
      ],
      'curve': {'t': [], 'videoSec': [], 'cam': [], 'left': [], 'right': []},
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trialReviewKneeAnglesProvider('trial').overrideWith((ref) async => data),
          trialVideoControllerProvider(
            'trial',
          ).overrideWith((ref) => Completer<TrialVideoPlaybackController>().future),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: KneeKeyAnglesCard(
                    runSessionId: 'trial',
                    trialIds: ['trial'],
                    trialColors: {'trial': Colors.blue},
                    trialLabels: {'trial': '目前試跳'},
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final card = tester.getRect(find.byType(KneeKeyAnglesCard));
    final cells = <Rect>[];
    for (var i = 0; i < kneeSlots; i++) {
      final value = find.text('${touchdowns[i]}° / ${minimums[i]}°');
      final cell = find.ancestor(of: value, matching: find.byType(InkWell)).first;
      final valueBox = tester.getRect(value);
      final cellBox = tester.getRect(cell);
      expect(valueBox.left, greaterThanOrEqualTo(cellBox.left));
      expect(valueBox.right, lessThanOrEqualTo(cellBox.right));
      expect(cellBox.right, lessThanOrEqualTo(card.right));
      expect(cells.any(cellBox.overlaps), isFalse);
      cells.add(cellBox);
    }
    expect(cells[0].top, cells[1].top);
    expect(cells[2].top, greaterThan(cells[0].bottom));

    await tester.ensureVisible(find.text('159° / 146°'));
    await tester.tap(find.text('159° / 146°'));
    await tester.pumpAndSettle();
    final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(chart.extraLinesData.verticalLines.single.x, 1);
  });

  testWidgets('knee curve ends at the final stance without later samples', (tester) async {
    Map<String, dynamic> location(double t) => {'cam': 0, 'videoSec': t, 't': t};
    final data = KneeAngles.fromJson({
      'toeOff': location(2.5),
      'steps': [
        {
          'label': '起跳步',
          'foot': 'left',
          'isTakeoff': true,
          'valid': true,
          'touchdown': location(2),
          'stanceEnd': location(2.5),
          'min': location(2.25),
          'kneeMinDeg': 124,
        },
      ],
      'curve': {
        't': [1.5, 2, 2.25, 2.5, 2.75, 3],
        'videoSec': [1.5, 2, 2.25, 2.5, 2.75, 3],
        'cam': [0, 0, 0, 0, 0, 0],
        'left': [110, 140, 124, 150, 175, 80],
        'right': [112, 90, 85, 95, 120, 130],
      },
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trialReviewKneeAnglesProvider('trial').overrideWith((ref) async => data),
          trialVideoControllerProvider(
            'trial',
          ).overrideWith((ref) => Completer<TrialVideoPlaybackController>().future),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: KneeCurveCard(runSessionId: 'trial')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chart = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(chart.maxX, 2.5);
    for (final series in chart.lineBarsData.take(2)) {
      expect(series.spots.map((spot) => spot.x), [1.5, 2, 2.25, 2.5]);
    }
    expect(chart.lineBarsData[2].spots.single, const FlSpot(2.25, 124));
  });

  Future<void> pumpKneePanel(WidgetTester tester, Map<String, KneeAngles> trials) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          for (final MapEntry(key: id, value: data) in trials.entries)
            trialReviewKneeAnglesProvider(id).overrideWith((ref) async => data),
          trialVideoControllerProvider(
            'trial',
          ).overrideWith((ref) => Completer<TrialVideoPlaybackController>().future),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: KneeAnglesPanel(
                runSessionId: 'trial',
                trialIds: trials.keys.toList(),
                trialColors: {for (final id in trials.keys) id: Colors.blue},
                trialLabels: {for (final id in trials.keys) id: id},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a take without run steps says no data, not a read failure', (tester) async {
    // what the server answers for such a take
    final empty = KneeAngles.fromJson({
      'cameraIndex': null,
      'fps': null,
      'toeOff': null,
      'steps': [],
      'curve': {'t': [], 'videoSec': [], 'cam': [], 'left': [], 'right': []},
    });
    await pumpKneePanel(tester, {'trial': empty});

    expect(find.text('沒有膝角資料'), findsNWidgets(2)); // the angles and the curve
    expect(find.textContaining('讀取失敗'), findsNothing);
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('a compared trial keeps its angles when the open trial has none', (tester) async {
    final other = KneeAngles.fromJson({
      'steps': [
        {'foot': 'left', 'valid': true, 'kneeTouchdownDeg': 150, 'kneeMinDeg': 120},
      ],
      'curve': {'t': [], 'videoSec': [], 'cam': [], 'left': [], 'right': []},
    });
    await pumpKneePanel(tester, {'trial': KneeAngles.empty(), 'other': other});

    expect(find.text('150° / 120°'), findsOneWidget);
    expect(find.text('沒有膝角資料'), findsOneWidget); // the open trial's curve
  });

  testWidgets('step frequency remains visible when step length is unavailable', (tester) async {
    final data = StepsData(
      avgCadenceSpm: 205,
      steps: [
        StepSample(stepIndex: 1, timeSec: 0.1, cam: 0, cadenceSpm: 200.126),
        StepSample(stepIndex: 2, timeSec: 0.4, cam: 0, cadenceSpm: 210),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trialVideoControllerProvider(
            'trial',
          ).overrideWith((ref) => Completer<TrialVideoPlaybackController>().future),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 800,
              child: StepLengthFrequencyChart(runSessionId: 'trial', data: data),
            ),
          ),
        ),
      ),
    );

    expect(find.text('步頻 (spm)'), findsWidgets);
    final chart = tester.widget<LineChart>(find.byType(LineChart)); // no step-length chart
    expect(chart.data.lineBarsData.single.spots.first.y, 200.126);
    expect(find.text('沒有步幅/步頻資料'), findsNothing);
  });

  testWidgets('multi-trial chart explains when every trial lacks step length', (tester) async {
    final data = StepsData(
      avgCadenceSpm: 205,
      steps: [
        StepSample(stepIndex: 1, timeSec: 0.1, cam: 0, cadenceSpm: 200),
        StepSample(stepIndex: 2, timeSec: 0.4, cam: 0, cadenceSpm: 210),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trialVideoControllerProvider(
            'trial',
          ).overrideWith((ref) => Completer<TrialVideoPlaybackController>().future),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 800,
              child: MultiTrialStepLengthChart(
                currentRunSessionId: 'trial',
                trials: {'trial': data},
                trialColors: const {'trial': Colors.blue},
                trialLabels: const {'trial': '目前試跳'},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('沒有有效步幅可供比較'), findsOneWidget);
  });

  testWidgets('step-length comparison has its own tab, with single-line ticks', (tester) async {
    final data = StepsData(
      steps: [
        StepSample(stepIndex: 1, timeSec: 0.1, cam: 0, stepLengthM: 1.723456),
        StepSample(stepIndex: 2, timeSec: 0.4, cam: 0, stepLengthM: 1.90),
        StepSample(stepIndex: 3, timeSec: 0.7, cam: 0, stepLengthM: 1.48),
      ],
    );
    final knee = KneeAngles.fromJson({
      'steps': [],
      'curve': {
        't': [1, 2],
        'videoSec': [1, 2],
        'cam': [0, 0],
        'left': [120, 130],
        'right': [110, 120],
      },
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trialReviewStepsProvider('trial').overrideWith((ref) async => data),
          trialReviewKneeAnglesProvider('trial').overrideWith((ref) async => knee),
          trialVideoControllerProvider(
            'trial',
          ).overrideWith((ref) => Completer<TrialVideoPlaybackController>().future),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 320,
                child: SingleChildScrollView(
                  child: MetricsPanel(
                    runSessionId: 'trial',
                    tab: ReviewTab.compare,
                    longJump: AsyncData(null),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final comparison = find.byType(MultiTrialStepLengthChart);
    expect(find.byType(KneeCurveCard), findsNothing);
    final chart = tester
        .widget<LineChart>(find.descendant(of: comparison, matching: find.byType(LineChart)))
        .data;
    final bar = chart.lineBarsData.single;
    final spot = bar.spots.first;
    expect(spot.y, 1.723456);
    final tooltip = chart.lineTouchData.touchTooltipData.getTooltipItems([
      LineBarSpot(bar, 0, spot),
    ]);
    expect(tooltip.single?.text, '1.72');
    final titles = find.descendant(
      of: comparison,
      matching: find.byWidgetPredicate(
        (widget) => widget is SideTitleWidget && widget.meta.axisSide == AxisSide.left,
      ),
    );
    expect(titles, findsAtLeastNWidgets(2));
    final labelRects = <Rect>[];
    for (final title in tester.widgetList<SideTitleWidget>(titles)) {
      final label = find.descendant(of: find.byWidget(title), matching: find.byType(Text));
      final paragraph = tester.renderObject<RenderParagraph>(label);
      final text = paragraph.text.toPlainText();
      expect(text, matches(RegExp(r'^\d+\.\d{2}$')));
      final selection = TextSelection(baseOffset: 0, extentOffset: text.length);
      expect(paragraph.getBoxesForSelection(selection), hasLength(1));
      expect(paragraph.didExceedMaxLines, isFalse);
      labelRects.add(tester.getRect(label));
    }
    labelRects.sort((a, b) => a.top.compareTo(b.top));
    for (var i = 1; i < labelRects.length; i++) {
      expect(labelRects[i].top, greaterThanOrEqualTo(labelRects[i - 1].bottom));
    }
  });

  testWidgets('labels the footprint chart as synchronized with playback', (tester) async {
    final data = StepsData(
      steps: [
        StepSample(stepIndex: 1, timeSec: 0.1, cam: 0, foot: 'left', worldXM: 1, worldYM: 0.5),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(width: 800, child: StepLateralPathChart(data: data)),
        ),
      ),
    );

    expect(find.text('同步腳步俯視路徑（固定比例，公尺）'), findsOneWidget);
    expect(find.text('等待影片同步'), findsOneWidget);
  });

  test('visible footsteps follow active camera and playback time', () {
    final data = StepsData(
      steps: [
        StepSample(stepIndex: 1, timeSec: 0.2, cam: 0),
        StepSample(stepIndex: 2, timeSec: 0.8, cam: 0),
        StepSample(stepIndex: 3, timeSec: 0.3, cam: 1),
        StepSample(stepIndex: 4, timeSec: 0.9, cam: 1),
        StepSample(stepIndex: 5, timeSec: 0.1, cam: 2),
      ],
    );

    final visible = visibleStepsAtPlayback(
      data,
      activeCameraIndex: 1,
      position: const Duration(milliseconds: 500),
    );

    expect(visible.map((step) => step.stepIndex), [1, 2, 3]);
  });
}
