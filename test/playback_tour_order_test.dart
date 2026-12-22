import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

/// On a wide screen the playback tour walks the left column top to bottom before the charts on
/// the right, as the page lays them out.
void main() {
  testWidgets('wide screen: video, information, actions, then the charts', (tester) async {
    tester.view.physicalSize = const Size(1550, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late List<GlobalKey?> order;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            order = [
              for (final step in GuideStepsFactory.getPlaybackSteps(context)) step.targetKey,
            ];
            return const SizedBox();
          },
        ),
      ),
    );
    final details = [
      GuideKeys.playbackPlayerKey,
      GuideKeys.playbackInfoKey,
      GuideKeys.playbackChartsKey,
      GuideKeys.playbackActionsKey,
    ];
    expect(order.where(details.contains), [
      GuideKeys.playbackPlayerKey,
      GuideKeys.playbackInfoKey,
      GuideKeys.playbackActionsKey,
      GuideKeys.playbackChartsKey,
    ]);
  });
}
