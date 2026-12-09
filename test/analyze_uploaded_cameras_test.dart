import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/unanalyzed_run_session_info.dart';
import 'package:frontend/feature/upload/upload_controller.dart';
import 'package:frontend/feature/upload/upload_provider.dart';
import 'package:frontend/feature/upload/widget/upload_enums.dart';
import 'package:frontend/feature/upload/widget/upload_form_provider.dart';
import 'package:frontend/feature/upload/widget/upload_seperately_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

/// The server either starts the analysis or says why it cannot.
class _AnalysisBackend extends FakeBackendRepo {
  _AnalysisBackend({this.refusal});
  final String? refusal;
  final List<String> started = [];

  @override
  Future<List<int>> analyzeUploadedCameras(String runSessionId) async {
    if (refusal != null) return Future.error(refusal!);
    started.add(runSessionId);
    return [1];
  }
}

void main() {
  _widgetTests();

  final completed = <(String, String)>[];
  setUp(completed.clear);

  UploadController controllerFor(_AnalysisBackend backend) {
    final controller = UploadController(
      backend: backend,
      onUploadCompleted: (runnerId, runSessionId) => completed.add((runnerId, runSessionId)),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  test('a take analysed with the uploaded cameras opens like a completed upload', () async {
    final backend = _AnalysisBackend();

    final refusal = await controllerFor(backend).analyzeUploadedCameras('runner-1', 'session-1');

    expect(refusal, isNull);
    expect(backend.started, ['session-1']);
    expect(completed, [('runner-1', 'session-1')]);
  });

  test('the server\'s reason is returned when it refuses, and nothing opens', () async {
    final backend = _AnalysisBackend(refusal: '沙坑相機（相機 3）沒有影片，跳遠無法分析');

    final refusal = await controllerFor(backend).analyzeUploadedCameras('runner-1', 'session-1');

    expect(refusal, '沙坑相機（相機 3）沒有影片，跳遠無法分析');
    expect(completed, isEmpty);
  });
}

/// The upload page with another member's pending take selected, as the unanalysed list leaves it.
Future<ProviderContainer> _pumpPendingTake(WidgetTester tester, _AnalysisBackend backend) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [backendProvider.overrideWithValue(backend)]);
  addTearDown(container.dispose);
  final keepAlive = [
    container.listen(uploadSeparatelyTypeProvider, (_, _) {}),
    container.listen(uploadSelectedRunSessionIdProvider, (_, _) {}),
    container.listen(uploadExternalSessionInfoProvider, (_, _) {}),
  ];
  addTearDown(() {
    for (final subscription in keepAlive) {
      subscription.close();
    }
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: SingleChildScrollView(child: UploadSeperatelyView())),
      ),
    ),
  );
  container.read(uploadSeparatelyTypeProvider.notifier).state = SperatedType.selectOne;
  container.read(uploadSelectedRunSessionIdProvider.notifier).state = 'session-1';
  container.read(uploadExternalSessionInfoProvider.notifier).state = UnanalyzedRunSessionInfo(
    runSessionId: 'session-1',
    runnerId: 'runner-1',
    runnerName: 'Amy',
    date: DateTime(2026, 12, 9),
    cameraCount: 3,
    fps: 60,
    note: '',
    unuploadedCameraIndexes: [1],
    videoPaths: ['a.mp4', null, 'c.mp4'],
  );
  await tester.pumpAndSettle();
  return container;
}

void _widgetTests() {
  testWidgets('a pending take with a missing camera can be analysed after a confirmation', (
    tester,
  ) async {
    final backend = _AnalysisBackend();
    await _pumpPendingTake(tester, backend);

    await tester.tap(find.text('用已上傳的相機分析'));
    await tester.pumpAndSettle();
    expect(find.textContaining('相機 2 沒有影片'), findsOneWidget);
    await tester.tap(find.text('確認'));
    await tester.pumpAndSettle();

    expect(backend.started, ['session-1']);
  });

  testWidgets('cancelling the confirmation starts nothing', (tester) async {
    final backend = _AnalysisBackend();
    await _pumpPendingTake(tester, backend);

    await tester.tap(find.text('用已上傳的相機分析'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    expect(backend.started, isEmpty);
  });

  testWidgets('the server\'s refusal is shown', (tester) async {
    final backend = _AnalysisBackend(refusal: '沙坑相機（相機 3）沒有影片，跳遠無法分析');
    await _pumpPendingTake(tester, backend);

    await tester.tap(find.text('用已上傳的相機分析'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('確認'));
    await tester.pumpAndSettle();

    expect(find.text('無法開始分析：沙坑相機（相機 3）沒有影片，跳遠無法分析'), findsOneWidget);
  });
}
