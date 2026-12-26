import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/trial_history_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

/// A server with 25 trials that answers a delete only once [answer] completes.
class _SlowServer implements BackendInterface {
  final trials = [
    for (var i = 0; i < 25; i++)
      RunSessionInfo(
        runSessionId: 't$i',
        runnerId: 'r',
        runnerName: 'A',
        date: DateTime(2026, 1, 30 - i),
        cameraCount: 1,
        fps: 60,
        note: '',
        status: 'done',
        progress: 100,
      ),
  ];
  final answer = Completer<void>();

  @override
  Future<List<RunSessionInfo>> getRunnerHistory(String runnerId) async => [...trials];

  @override
  Future<void> deleteRunSession(String runSessionId) async {
    trials.removeWhere((trial) => trial.runSessionId == runSessionId);
    await answer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final scrolls in [false, true]) {
    testWidgets('deleting the open trial opens the next one (scrolled away: $scrolls)', (
      tester,
    ) async {
      final server = _SlowServer();
      final container = ProviderContainer(
        overrides: [
          backendProvider.overrideWithValue(server),
          runnerProvider.overrideWith((ref) async => []),
          runnerHistoryProvider('r').overrideWith((ref) => server.getRunnerHistory('r')),
        ],
      );
      addTearDown(container.dispose);
      container.read(trialReviewSelectedRunnerIdProvider.notifier).state = 'r';
      container.read(trialReviewSelectedRunSessionIdProvider.notifier).state = 't0';
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: TrialHistoryView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();
      if (scrolls) {
        await tester.drag(find.byType(ListView), const Offset(0, -1500));
        await tester.pumpAndSettle();
      }

      server.answer.complete();
      await tester.pumpAndSettle();
      expect(container.read(trialReviewSelectedRunSessionIdProvider), 't1');
    });
  }
}
