import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/comparison_trails.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/comparison_trails_overlay.dart';

class _TrailsBackend extends FakeBackendRepo {
  final List<List<String>> asked = [];

  @override
  Future<ComparisonTrails> getRunSessionComparisonTrails(
    String runSessionId,
    List<String> others,
  ) async {
    asked.add(others);
    return ComparisonTrails.fromJson({
      'cameras': {
        '1': [
          for (final other in others)
            {
              'runSessionId': other,
              'points': [
                [10, 20],
                [30, 5],
                [50, 25],
              ],
            },
        ],
      },
    });
  }
}

void main() {
  test('reads each camera\'s trails from the server reply', () {
    final trails = ComparisonTrails.fromJson({
      'cameras': {
        '0': [
          {
            'runSessionId': 'before',
            'points': [
              [756.1, 539.0],
              [600, 480.5],
            ],
          },
        ],
        '1': <dynamic>[],
      },
    });

    expect(trails.forCamera(0).single.runSessionId, 'before');
    expect(trails.forCamera(0).single.points, const [Offset(756.1, 539), Offset(600, 480.5)]);
    expect(trails.forCamera(1), isEmpty);
    expect(trails.forCamera(2), isEmpty); // a camera the server drew nothing on
  });

  test('asks the server only once trials are picked for comparison', () async {
    final backend = _TrailsBackend();
    final container = ProviderContainer(overrides: [backendProvider.overrideWithValue(backend)]);
    addTearDown(container.dispose);
    container.listen(trialReviewComparisonTrailsProvider('now'), (_, _) {});

    expect(
      await container.read(trialReviewComparisonTrailsProvider('now').future),
      isA<ComparisonTrails>(),
    );
    expect(backend.asked, isEmpty);

    container.read(trialReviewComparisonIdsProvider.notifier).state = {'b', 'a'};
    final trails = await container.read(trialReviewComparisonTrailsProvider('now').future);

    expect(backend.asked, [
      ['b', 'a'],
    ]);
    expect(trails.forCamera(1).map((t) => t.runSessionId), ['b', 'a']);
  });

  testWidgets('each compared trial is drawn faded, in its chart color', (tester) async {
    final backend = _TrailsBackend();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          backendProvider.overrideWithValue(backend),
          trialReviewComparisonIdsProvider.overrideWith((ref) => {'b', 'a'}),
        ],
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 100,
            height: 50,
            child: ComparisonTrailsOverlay(runSessionId: 'now', cameraIndex: 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<ComparisonTrailsPainter>()
        .single;
    final colors = assignTrialColors(['now', 'b', 'a']);
    expect(painter.lines.map((line) => line.points.length), [3, 3]);
    for (final (line, id) in [(painter.lines[0], 'b'), (painter.lines[1], 'a')]) {
      expect(line.color.a, lessThan(1.0), reason: 'an older trial is faded');
      expect(line.color.withValues(alpha: 1), colors[id]!.withValues(alpha: 1));
    }
  });

  testWidgets('a camera without trails draws nothing', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          backendProvider.overrideWithValue(_TrailsBackend()),
          trialReviewComparisonIdsProvider.overrideWith((ref) => {'b'}),
        ],
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: ComparisonTrailsOverlay(runSessionId: 'now', cameraIndex: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<ComparisonTrailsPainter>(),
      isEmpty,
    );
  });
}
