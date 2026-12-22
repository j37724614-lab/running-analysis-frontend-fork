import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/playback/widget/playback_details.dart';

/// On a wide screen the playback page keeps the video, its information and the actions on the
/// left and the charts on the right, whatever their heights and whichever loads first.
void main() {
  Widget part(String name, double height) =>
      SizedBox(key: ValueKey(name), height: height, child: Text(name));

  Future<void> show(
    WidgetTester tester, {
    double video = 480,
    double charts = 1400,
    Widget? comparison,
  }) async {
    tester.view.physicalSize = const Size(1550, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          child: PlaybackDetails(
            comparison: comparison,
            video: part('video', video),
            charts: part('charts', charts),
            info: part('info', 230),
            actions: part('actions', 100),
          ),
        ),
      ),
    );
  }

  Offset at(WidgetTester tester, String name) => tester.getTopLeft(find.byKey(ValueKey(name)));

  void expectTwoColumns(WidgetTester tester) {
    final video = at(tester, 'video');
    final charts = at(tester, 'charts');
    final info = at(tester, 'info');
    final actions = at(tester, 'actions');
    expect(charts.dx, greaterThan(video.dx + 500), reason: 'the charts sit in the right column');
    expect(charts.dy, video.dy, reason: 'level with the video');
    expect(info.dx, video.dx, reason: 'the information under the video');
    expect(info.dy, greaterThan(video.dy));
    expect(actions.dx, video.dx);
    expect(actions.dy, greaterThan(info.dy));
  }

  testWidgets('the charts are on the right of the video', (tester) async {
    await show(tester);
    expectTwoColumns(tester);
  });

  testWidgets('a video taller than the charts keeps them on the right', (tester) async {
    await show(tester, video: 1600, charts: 300);
    expectTwoColumns(tester);
  });

  testWidgets('charts still loading (short) stay on the right', (tester) async {
    await show(tester, video: 100, charts: 40);
    expectTwoColumns(tester);
  });

  testWidgets('a comparison report spans both columns, the video and charts level below it', (
    tester,
  ) async {
    await show(tester, comparison: part('comparison', 570));
    final comparison = at(tester, 'comparison');
    final video = at(tester, 'video');
    expect(comparison.dx, video.dx);
    expect(comparison.dy, lessThan(video.dy));
    expect(
      tester.getTopRight(find.byKey(const ValueKey('comparison'))).dx,
      tester.getTopRight(find.byKey(const ValueKey('charts'))).dx,
      reason: 'across the whole width, over the charts too',
    );
    expectTwoColumns(tester);
  });
}
