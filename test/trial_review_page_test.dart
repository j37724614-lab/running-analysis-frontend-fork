import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/knee_angles.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/entities/step_data.dart';
import 'package:frontend/feature/trial_review/trial_review_page.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/knee_angles_card.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_tab.dart';
import 'package:frontend/feature/trial_review/widget/multi_trial_step_length_chart.dart';
import 'package:frontend/feature/trial_review/widget/step_length_frequency_chart.dart';
import 'package:frontend/feature/trial_review/widget/trial_result_strip.dart';
import 'package:frontend/feature/trial_review/widget/trial_video_controller.dart';
import 'package:frontend/feature/trial_review/widget/triple_video_panel.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final jump = LongJumpResult.fromJson({
  'status': 'jump',
  'flight_time_s': 0.57,
  'headline_m': 5.42,
  'distance': {
    'official_m': 5.42,
    'actual_m': 5.51,
    'landing_into_pit_m': 3.42,
    'board_offset_m': 2.0,
  },
  'takeoff': {'foul': false, 'toe_to_line_m': 0.09, 'line_source': 'board'},
  'events': {
    'board_contact': {'frame': 268, 'time_s': 4.47},
    'toe_off': {'frame': 276, 'time_s': 4.60},
    'sand_landing': {'frame': 310, 'time_s': 5.17},
  },
  'approach': {
    'speed_mps': 6.94,
    'stride_lengths_m': [2.05, 2.40, 2.32],
  },
  'warnings': ['front_camera_sync_disagrees'],
});

final foul = LongJumpResult.fromJson({
  'status': 'foul',
  'flight_time_s': 0.56,
  'headline_m': 5.31,
  'distance': {'official_m': 5.31, 'actual_m': 5.28, 'board_offset_m': 2.0},
  'takeoff': {'foul': true, 'uncertain': true, 'toe_to_line_m': -0.03, 'line_source': 'board'},
  'approach': {
    'speed_mps': 7.02,
    'stride_lengths_m': [2.05, 2.40, 2.32],
  },
});

final noTakeoff = LongJumpResult.fromJson({
  'status': 'no_takeoff',
  'failure': {
    'longest_airborne_s': 0.14,
    'required_airborne_s': 0.3,
    'approach_speed_mps': 6.1,
    'contacts_past_line': 3,
  },
  'warnings': ['no_takeoff_run_through'],
});

final lost = LongJumpResult.fromJson({
  'status': 'tracking_lost',
  'warnings': ['too_few_pose_frames'],
});

final steps = StepsData(
  avgStepLengthM: 2.01,
  avgCadenceSpm: 230,
  steps: [
    for (var i = 0; i < 6; i++)
      StepSample(
        stepIndex: i + 1,
        timeSec: 1 + i * 0.25,
        cam: 0,
        foot: i.isEven ? 'left' : 'right',
        stepLengthM: i == 0 ? null : 1.6 + i * 0.15,
        cadenceSpm: i == 0 ? null : 205.0 + i * 8,
      ),
  ],
);

final knee = KneeAngles.fromJson({
  'steps': [
    for (var i = 0; i < kneeSlots; i++)
      {
        'foot': i.isEven ? 'left' : 'right',
        'valid': true,
        'kneeTouchdownDeg': 150 + i,
        'kneeMinDeg': 130 + i,
        'kneeFlexionDeg': 20,
      },
  ],
  'curve': {'t': [], 'videoSec': [], 'cam': [], 'left': [], 'right': []},
});

/// A long jump's steps end with its landing, which carries the distance but not whether it was a foul.
final jumpSteps = StepsData(
  avgStepLengthM: 2.01,
  avgCadenceSpm: 230,
  steps: [
    ...steps.steps,
    StepSample(stepIndex: 7, timeSec: 3, cam: 0, eventType: 'final_landing', stepLengthM: 5.31),
  ],
);

RunSessionInfo session(String id, {bool isLongJump = false, String? jumpStatus, double? jumpM}) =>
    RunSessionInfo(
      runSessionId: id,
      runnerId: 'runner',
      runnerName: '選手 A',
      date: DateTime(2026, 12, 24, 15, 48),
      cameraCount: 2,
      fps: 60,
      avgStepLength: 2.01,
      note: '',
      status: 'done',
      progress: 100,
      isLongJump: isLongJump,
      longJumpStatus: jumpStatus,
      longJumpDistanceM: jumpM,
    );

Future<void> pumpPage(
  WidgetTester tester,
  LongJumpResult? result, {
  Size size = const Size(1440, 900),
  String locale = 'zh',
  Future<LongJumpResult?> Function()? loadResult,
  Future<RunSessionInfo> Function()? loadInfo,
  StepsData? trialSteps,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runnerProvider.overrideWith(
          (ref) async => [RunnerInfo(id: 'runner', name: '選手 A', lastVideoId: 'trial')],
        ),
        runnerHistoryProvider(
          'runner',
        ).overrideWith((ref) async => [session('trial'), session('other-trial')]),
        videoInfoProvider(
          'trial',
        ).overrideWith((ref) => loadInfo == null ? session('trial') : loadInfo()),
        longJumpResultProvider(
          'trial',
        ).overrideWith((ref) => loadResult?.call() ?? Future.value(result)),
        trialReviewStepsProvider.overrideWith((ref, id) async => trialSteps ?? steps),
        trialReviewKneeAnglesProvider.overrideWith((ref, id) async => knee),
        topdownReviewCameraIndicesProvider('trial').overrideWith((ref) async => const []),
        trialVideoControllerProvider(
          'trial',
        ).overrideWith((ref) => Completer<TrialVideoPlaybackController>().future),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: TrialReviewPage(runnerId: 'runner', videoId: 'trial'),
        ),
      ),
    ),
  );
  await settle(tester);
}

/// The video spinner never stops, so pumpAndSettle would time out.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> openTab(WidgetTester tester, String label) async {
  final segment = find.descendant(
    of: find.byType(SegmentedButton<ReviewTab>),
    matching: find.text(label),
  );
  await tester.ensureVisible(segment);
  await tester.tap(segment);
  await settle(tester);
}

Finder inStrip(String text) =>
    find.descendant(of: find.byType(TrialResultStrip), matching: find.textContaining(text));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // The test font is one em per letter, about twice the width of English text.
  setUpAll(() async {
    final font = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    ).readAsBytesSync();
    await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(font)))).load();
  });

  testWidgets('one tab at a time, the video stays', (tester) async {
    await pumpPage(tester, jump);
    final video = tester.element(find.byType(TripleVideoPanel));
    expect(find.byType(LongJumpTab), findsOneWidget);
    expect(find.byType(StepLengthFrequencyChart), findsNothing);

    await openTab(tester, '助跑');
    expect(find.byType(LongJumpTab), findsNothing);
    expect(find.byType(StepLengthFrequencyChart), findsOneWidget);
    await openTab(tester, '膝角');
    expect(find.byType(KneeAnglesPanel), findsOneWidget);
    await openTab(tester, '比較');
    expect(find.byType(MultiTrialStepLengthChart), findsOneWidget);
    expect(find.byType(KneeAnglesPanel), findsNothing);

    expect(tester.element(find.byType(TripleVideoPanel)), same(video));
  });

  testWidgets('a jump: result, verdict and three numbers, once', (tester) async {
    await pumpPage(tester, jump);
    for (final text in ['5.42 m', '有效試跳', '9 cm', '6.94 m/s', '0.57 s', '需確認 1 項']) {
      expect(inStrip(text), findsOneWidget, reason: text);
    }
    expect(find.text('0.57 s'), findsOneWidget); // no second large flight time
    expect(find.text('6.94 m/s'), findsOneWidget);
  });

  testWidgets('a foul says how far over, and that it does not count', (tester) async {
    await pumpPage(tester, foul);
    expect(
      find.descendant(of: find.byType(TrialResultStrip), matching: find.text('3 cm')),
      findsOneWidget,
    );
    for (final text in ['5.31 m', '腳尖超過起跳線', '7.02 m/s', '正式比賽中踩線犯規不計成績']) {
      expect(inStrip(text), findsOneWidget, reason: text);
    }
    expect(inStrip('踏板損失'), findsNothing);
    expect(inStrip('差距在骨架點誤差範圍內'), findsOneWidget);
  });

  testWidgets('no take-off: the outcome is the headline', (tester) async {
    await pumpPage(tester, noTakeoff);
    expect(inStrip('未起跳'), findsOneWidget);
    expect(inStrip('0.14 s'), findsOneWidget);
    expect(find.byType(LongJumpTab), findsOneWidget);
  });

  testWidgets('cannot be analysed: the reasons are open and there is no jump tab', (tester) async {
    await pumpPage(tester, lost);
    expect(inStrip('無法分析'), findsWidgets);
    expect(inStrip('• '), findsOneWidget);
    expect(find.text('起跳落地'), findsNothing);
    expect(find.byType(StepLengthFrequencyChart), findsOneWidget);
  });

  testWidgets('not a long jump: averages in the strip, no jump tab', (tester) async {
    await pumpPage(tester, null);
    expect(inStrip('2.01 m'), findsOneWidget);
    expect(find.textContaining('2.01 m'), findsOneWidget); // not again in the chart
    expect(find.text('起跳落地'), findsNothing);
  });

  group('a long jump whose verdict is not here', () {
    Future<RunSessionInfo> longJumpInfo() async => session('trial', isLongJump: true);

    testWidgets('shows the distance as unjudged while loading, then the foul', (tester) async {
      final answer = Completer<LongJumpResult?>();
      await pumpPage(
        tester,
        null,
        loadResult: () => answer.future,
        loadInfo: longJumpInfo,
        trialSteps: jumpSteps,
      );
      expect(inStrip('正在讀取跳遠判定'), findsOneWidget);
      expect(inStrip('5.31 m'), findsOneWidget);

      answer.complete(foul);
      await settle(tester);
      expect(inStrip('正在讀取跳遠判定'), findsNothing);
      expect(inStrip('5.31 m'), findsOneWidget);
      expect(inStrip('腳尖超過起跳線'), findsOneWidget);
    });

    for (final (what, loadInfo) in [
      ('', longJumpInfo),
      (', nor its basic data', () async => throw StateError('no info')),
    ]) {
      testWidgets('says so when it cannot be read$what, and can be retried', (tester) async {
        var tries = 0;
        await pumpPage(
          tester,
          null,
          loadResult: () async => tries++ == 0 ? throw StateError('offline') : foul,
          loadInfo: loadInfo,
          trialSteps: jumpSteps,
        );
        expect(inStrip('跳遠判定讀取失敗'), findsOneWidget);
        expect(inStrip('還不知道這一跳有沒有犯規'), findsOneWidget);
        expect(inStrip('5.31 m'), findsOneWidget);

        await tester.tap(inStrip('重試'));
        await settle(tester);
        expect(inStrip('跳遠判定讀取失敗'), findsNothing);
        expect(inStrip('腳尖超過起跳線'), findsOneWidget);
      });
    }
  });

  testWidgets('a trial opened while it was analysed says its verdict is still being read', (
    tester,
  ) async {
    final answers = [Future<LongJumpResult?>.value(), Completer<LongJumpResult?>().future];
    await pumpPage(
      tester,
      null,
      loadResult: () => answers.removeAt(0), // no result yet; asked again once it is analysed
      loadInfo: () async => session('trial', isLongJump: true),
      trialSteps: jumpSteps,
    );
    ProviderScope.containerOf(
      tester.element(find.byType(TrialResultStrip)),
    ).invalidate(longJumpResultProvider('trial'));
    await settle(tester);
    expect(inStrip('正在讀取跳遠判定'), findsOneWidget);
    expect(inStrip('5.31 m'), findsOneWidget);
  });

  testWidgets('the result shows even when the basic data cannot be read', (tester) async {
    await pumpPage(tester, foul, loadInfo: () async => throw StateError('no info'));
    expect(inStrip('5.31 m'), findsOneWidget);
    expect(inStrip('腳尖超過起跳線'), findsOneWidget);
  });

  testWidgets('a foul the basic data knows of is shown as one without the full result', (
    tester,
  ) async {
    await pumpPage(
      tester,
      null,
      loadResult: () async => throw StateError('offline'),
      loadInfo: () async => session('trial', isLongJump: true, jumpStatus: 'foul', jumpM: 5.31),
    );
    expect(inStrip('5.31 m'), findsOneWidget);
    expect(inStrip('犯規 · 越線'), findsOneWidget);
    expect(inStrip('還不知道'), findsNothing);
    expect(inStrip('重試'), findsOneWidget);
  });

  testWidgets('a retry shows that it is loading', (tester) async {
    final answers = [
      () async => throw StateError('offline'),
      () => Completer<LongJumpResult?>().future,
    ];
    await pumpPage(
      tester,
      null,
      loadResult: () => answers.removeAt(0)(),
      loadInfo: () async => session('trial', isLongJump: true),
    );
    await tester.tap(inStrip('重試'));
    await settle(tester);
    expect(inStrip('正在讀取跳遠判定'), findsOneWidget);
    expect(inStrip('跳遠判定讀取失敗'), findsNothing);
  });

  testWidgets('a lost connection says so while it is retried by itself', (tester) async {
    await pumpPage(
      tester,
      null,
      loadResult: () async => throw Exception('connection lost'),
      loadInfo: () async => session('trial', isLongJump: true),
    );
    expect(inStrip('跳遠判定讀取失敗'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no word of a jump before it is known to be one', (tester) async {
    await pumpPage(
      tester,
      null,
      loadResult: () => Completer<LongJumpResult?>().future,
      loadInfo: () => Completer<RunSessionInfo>().future,
    );
    expect(inStrip('跳遠判定'), findsNothing);
  });

  testWidgets('a run that is no long jump does not wait for a verdict', (tester) async {
    await pumpPage(tester, null, loadResult: () async => throw StateError('offline'));
    expect(inStrip('2.01 m'), findsOneWidget);
    expect(inStrip('跳遠判定'), findsNothing);
  });

  testWidgets('an old long jump without a result keeps its distance', (tester) async {
    await pumpPage(tester, null, trialSteps: jumpSteps);
    expect(inStrip('5.31 m'), findsOneWidget);
  });

  for (final (what, loadResult) in <(String, Future<LongJumpResult?> Function())>[
    ('loading', () => Completer<LongJumpResult?>().future),
    ('failed', () async => throw StateError('offline')),
  ]) {
    testWidgets('a verdict that is $what fits a phone', (tester) async {
      for (final locale in ['zh', 'en']) {
        await pumpPage(
          tester,
          null,
          size: const Size(390, 844),
          locale: locale,
          loadResult: loadResult,
          loadInfo: () async => session('trial', isLongJump: true),
          trialSteps: jumpSteps,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  for (final locale in ['zh', 'en']) {
    for (final size in const [Size(390, 844), Size(1280, 720), Size(1440, 900)]) {
      testWidgets('nothing overflows at ${size.width.round()} ($locale)', (tester) async {
        for (final result in [jump, foul, noTakeoff, lost, null]) {
          await pumpPage(tester, result, size: size, locale: locale);
          final labels = tester
              .widget<SegmentedButton<ReviewTab>>(find.byType(SegmentedButton<ReviewTab>))
              .segments
              .map((s) => (s.label! as Text).data!)
              .toList();
          for (final label in labels) {
            await openTab(tester, label);
            expect(tester.takeException(), isNull, reason: '${result?.status} $label');
          }
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  }
}
