import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/feature/playback/playback_provider.dart';
import 'package:frontend/feature/playback/widget/session_actions_view.dart';
import 'package:frontend/feature/playback/widget/video_player_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

/// A failed take: the server says why, and analyses it again on request.
class _FailedTakeBackend extends FakeBackendRepo {
  _FailedTakeBackend({this.errorMessage, this.refusal});
  final String? errorMessage;
  final String? refusal;
  final List<String> reanalysed = [];

  @override
  Future<RunSessionInfo> getRunSessionInfo(String videoId) async => RunSessionInfo(
    runSessionId: videoId,
    runnerId: 'runner-1',
    runnerName: 'Jumper',
    date: DateTime(2026, 12, 10),
    cameraCount: 3,
    fps: 60,
    note: '',
    status: 'failed',
    errorMessage: errorMessage,
    progress: 0,
  );

  @override
  Future<void> reanalyzeRunSession(String runSessionId) async {
    if (refusal != null) return Future.error(refusal!);
    reanalysed.add(runSessionId);
  }
}

Future<void> _pump(WidgetTester tester, _FailedTakeBackend backend, {Widget? view}) async {
  tester.view.physicalSize = const Size(1200, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [backendProvider.overrideWithValue(backend)]);
  addTearDown(container.dispose);
  container.read(playbackSelectedRunnerIdProvider.notifier).state = 'runner-1';
  container.read(playbackSelectedRunSessionIdProvider.notifier).state = 'session-1';
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: view ?? const SessionActionsView())),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('the failure reason is read from the server', () {
    final info = RunSessionInfo.fromJson({
      'runSessionId': 's',
      'runnerId': 'r',
      'runnerName': 'n',
      'date': '2026-12-10T10:00:00',
      'cameraCount': 1,
      'fps': 60,
      'note': '',
      'status': 'failed',
      'errorMessage': '相機 1 的畫面中找不到選手。',
    });
    expect(info.errorMessage, '相機 1 的畫面中找不到選手。');
  });

  testWidgets('a failed take shows why and can be analysed again', (tester) async {
    final backend = _FailedTakeBackend(errorMessage: '相機 2 的畫面中找不到選手。請確認這台相機有拍到助跑的選手，再重錄這一趟。');
    await _pump(tester, backend);

    expect(find.textContaining('相機 2 的畫面中找不到選手'), findsOneWidget);
    await tester.tap(find.text('重新分析'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '重新分析'));
    await tester.pumpAndSettle();

    expect(backend.reanalysed, ['session-1']);
    expect(find.text('已重新排入分析'), findsOneWidget);
  });

  testWidgets('without a reason from the server a general one is shown', (tester) async {
    await _pump(tester, _FailedTakeBackend());

    expect(find.textContaining('伺服器還沒有記錄失敗原因'), findsOneWidget);
  });

  testWidgets('the server\'s refusal is shown', (tester) async {
    final backend = _FailedTakeBackend(refusal: '只有分析失敗的那一趟可以重新分析');
    await _pump(tester, backend);

    await tester.tap(find.text('重新分析'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '重新分析'));
    await tester.pumpAndSettle();

    expect(backend.reanalysed, isEmpty);
    expect(find.textContaining('無法重新分析：只有分析失敗的那一趟可以重新分析'), findsOneWidget);
  });

  testWidgets('the failed card where the video would be says why', (tester) async {
    final backend = _FailedTakeBackend(errorMessage: '影片不完整，讀不到結尾：相機 1（82/312 格）。');
    await _pump(tester, backend, view: const VideoPlayerView());

    expect(find.textContaining('相機 1（82/312 格）'), findsOneWidget);
  });

  testWidgets('a take that failed before reasons were kept still says what to do', (tester) async {
    await _pump(tester, _FailedTakeBackend(), view: const VideoPlayerView());

    expect(find.textContaining('伺服器還沒有記錄失敗原因'), findsOneWidget);
  });
}
