import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/feature/playback/playback_provider.dart';
import 'package:frontend/feature/playback/widget/delete_session_dialog.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

RunSessionInfo _session(String id) => RunSessionInfo(
  runSessionId: id,
  runnerId: 'r1',
  runnerName: 'Amy',
  date: DateTime(2026, 12, 8),
  cameraCount: 3,
  fps: 60,
  note: '',
  status: 'failed',
  progress: 0,
);

/// Keeps one runner's history in the backend's original order.
class _HistoryBackend extends FakeBackendRepo {
  _HistoryBackend(List<String> ids) : history = ids.map(_session).toList();

  final List<RunSessionInfo> history;
  final List<String> deleted = [];

  @override
  Future<List<RunSessionInfo>> getRunnerHistory(String runnerId) async => List.of(history);

  @override
  Future<void> deleteRunSession(String runSessionId) async {
    deleted.add(runSessionId);
    history.removeWhere((s) => s.runSessionId == runSessionId);
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _HistoryBackend backend,
  String target, {
  StateProvider<String?>? selectedSessionIdProvider,
}) async {
  final container = ProviderContainer(overrides: [backendProvider.overrideWithValue(backend)]);
  addTearDown(container.dispose);
  container.read((selectedSessionIdProvider ?? playbackSelectedRunSessionIdProvider).notifier).state =
      target;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => showDeleteRunSessionDialog(
                context: context,
                ref: ref,
                runSessionId: target,
                runnerId: 'r1',
                selectedSessionIdProvider: selectedSessionIdProvider,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return container;
}

Future<void> _confirm(WidgetTester tester) async {
  final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
  await tester.tap(find.text(l10n.delete));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('deleting a session in the middle selects the one that took its place', (
    tester,
  ) async {
    final backend = _HistoryBackend(['a', 'b', 'c', 'd']);
    final container = await _pump(tester, backend, 'b');
    await _confirm(tester);

    expect(backend.deleted, ['b']);
    expect(container.read(playbackSelectedRunSessionIdProvider), 'c');
  });

  testWidgets('deleting the last session selects the new last one', (tester) async {
    final backend = _HistoryBackend(['a', 'b', 'c']);
    final container = await _pump(tester, backend, 'c');
    await _confirm(tester);

    expect(container.read(playbackSelectedRunSessionIdProvider), 'b');
  });

  testWidgets('deleting uses the adjacent record in the displayed date order', (tester) async {
    final backend = _HistoryBackend(['old', 'new', 'middle']);
    backend.history[0].date = DateTime(2026, 12, 7);
    backend.history[1].date = DateTime(2026, 12, 9);
    final container = await _pump(tester, backend, 'middle');
    await _confirm(tester);

    expect(container.read(playbackSelectedRunSessionIdProvider), 'old');
  });

  testWidgets('deleting the only session clears the selection', (tester) async {
    final backend = _HistoryBackend(['a']);
    final container = await _pump(tester, backend, 'a');
    await _confirm(tester);

    expect(container.read(playbackSelectedRunSessionIdProvider), isNull);
  });

  testWidgets('cancelling deletes nothing', (tester) async {
    final backend = _HistoryBackend(['a', 'b']);
    final container = await _pump(tester, backend, 'a');
    final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();

    expect(backend.deleted, isEmpty);
    expect(container.read(playbackSelectedRunSessionIdProvider), 'a');
  });

  testWidgets('deleting from trial review moves trial review\'s selection, not playback\'s', (
    tester,
  ) async {
    final backend = _HistoryBackend(['a', 'b', 'c']);
    final container = await _pump(
      tester,
      backend,
      'b',
      selectedSessionIdProvider: trialReviewSelectedRunSessionIdProvider,
    );
    await _confirm(tester);

    expect(backend.deleted, ['b']);
    expect(container.read(trialReviewSelectedRunSessionIdProvider), 'c');
    expect(container.read(playbackSelectedRunSessionIdProvider), isNull);
  });
}
