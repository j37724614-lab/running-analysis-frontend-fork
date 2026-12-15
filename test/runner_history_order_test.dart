import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';

class _Authenticated extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('test-token', 'runner-owner');
}

class _HistoryBackend extends FakeBackendRepo {
  final histories = <String, List<RunSessionInfo>>{};

  @override
  Future<List<RunSessionInfo>> getRunnerHistory(String runnerId) async => histories[runnerId]!;
}

RunSessionInfo _session(String id, String runnerId, int hour) => RunSessionInfo(
  runSessionId: id,
  runnerId: runnerId,
  runnerName: runnerId,
  date: DateTime(2026, 12, 14, hour),
  cameraCount: 1,
  fps: 60,
  note: '',
  status: 'done',
  progress: 100,
);

void main() {
  test('history is newest first across runners and refreshes', () async {
    final backend = _HistoryBackend();
    final first = backend.histories['r1'] = [
      _session('old', 'r1', 9),
      _session('new', 'r1', 12),
      _session('middle', 'r1', 10),
    ];
    backend.histories['r2'] = [_session('other-old', 'r2', 8), _session('other-new', 'r2', 11)];
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_Authenticated.new),
        backendProvider.overrideWithValue(backend),
      ],
    );
    addTearDown(container.dispose);

    final history = runnerHistoryProvider('r1');
    container.listen(history, (_, _) {});
    expect((await container.read(history.future)).map((run) => run.runSessionId), [
      'new',
      'middle',
      'old',
    ]);
    expect(first.map((run) => run.runSessionId), ['old', 'new', 'middle']);
    expect(
      (await container.read(runnerHistoryProvider('r2').future)).map((run) => run.runSessionId),
      ['other-new', 'other-old'],
    );

    first.add(_session('latest', 'r1', 14));
    expect((await container.refresh(history.future)).map((run) => run.runSessionId), [
      'latest',
      'new',
      'middle',
      'old',
    ]);
  });
}
