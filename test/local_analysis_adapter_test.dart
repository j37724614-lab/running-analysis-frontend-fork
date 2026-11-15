import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/analysis/analysis_event.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/analysis/local_analysis_adapter.dart';
import 'package:frontend/feature/analysis/local_analysis_artifact_cleaner.dart';
import 'package:frontend/feature/analysis/local_sync_job_store.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:runner_pose/runner_analysis.dart';

class FakeLocalPlatform implements RunnerAnalysisPlatform {
  final events = StreamController<LocalAnalysisEvent>.broadcast();
  LocalAnalysisRequest? request;
  var cancelCalls = 0;
  var disposeCalls = 0;

  @override
  Stream<LocalAnalysisEvent> analyze(LocalAnalysisRequest request) {
    this.request = request;
    return events.stream;
  }

  @override
  Future<void> cancel() async => cancelCalls++;

  @override
  Future<void> dispose() async {
    disposeCalls++;
    if (!events.isClosed) await events.close();
  }
}

class FakeLocalResultSynchronizer implements LocalResultSynchronizer {
  AnalysisRequest? request;
  String? bundlePath;
  var cancelCalls = 0;

  @override
  Future<LocalSyncResult> sync(
    AnalysisRequest request,
    String bundlePath, {
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    this.request = request;
    this.bundlePath = bundlePath;
    onProgress?.call(25, 100);
    onProgress?.call(100, 100);
    return const LocalSyncResult(runSessionId: 'session-local', analysisRunId: 'run-local');
  }

  @override
  Future<void> cancel() async => cancelCalls++;
}

class FakeLocalAnalysisArtifactCleaner implements LocalAnalysisArtifactCleaner {
  String? bundlePath;
  List<String>? inputVideoPaths;

  @override
  Future<void> removeSynchronizedArtifacts({
    required String bundlePath,
    required List<String> inputVideoPaths,
  }) async {
    this.bundlePath = bundlePath;
    this.inputVideoPaths = inputVideoPaths;
  }
}

class MemoryLocalSyncJobStore implements LocalSyncJobStore {
  PendingLocalSyncJob? job;

  @override
  Future<void> save(PendingLocalSyncJob job) async => this.job = job;

  @override
  Future<PendingLocalSyncJob?> load() async => job;

  @override
  Future<void> clear(String requestId) async {
    if (job?.request.requestId == requestId) job = null;
  }
}

class HangingLocalResultSynchronizer implements LocalResultSynchronizer {
  final completer = Completer<LocalSyncResult>();

  @override
  Future<LocalSyncResult> sync(
    AnalysisRequest request,
    String bundlePath, {
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) => completer.future;

  @override
  Future<void> cancel() async {}
}

class FlakyLocalResultSynchronizer implements LocalResultSynchronizer {
  var calls = 0;

  @override
  Future<LocalSyncResult> sync(
    AnalysisRequest request,
    String bundlePath, {
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    calls++;
    if (calls == 1) throw StateError('temporary network failure');
    return const LocalSyncResult(runSessionId: 'session-local', analysisRunId: 'run-local');
  }

  @override
  Future<void> cancel() async {}
}

AnalysisRequest request() => AnalysisRequest(
  runnerId: 'runner-1',
  date: DateTime(2026, 10, 4),
  cameraCount: 1,
  fps: 60,
  videos: const [
    AnalysisVideoInput(
      cameraIndex: 0,
      fps: 59.94,
      rotationDegrees: 90,
      frameWidth: 1920,
      frameHeight: 1080,
      path: '/tmp/input.mov',
    ),
  ],
);

AnalysisRequest calibratedLongJumpRequest() => AnalysisRequest(
  runnerId: 'runner-1',
  date: DateTime(2026, 10, 8),
  cameraCount: 1,
  fps: 60,
  isLongJump: true,
  videos: const [
    AnalysisVideoInput(
      cameraIndex: 0,
      fps: 60,
      rotationDegrees: 0,
      // Upload All does not know the video size; native reads it from the file.
      frameWidth: 0,
      frameHeight: 0,
      path: '/tmp/jump.mov',
      anchors: AnchorResult(
        points: [
          AnchorPoint(0.1, 0.2),
          AnchorPoint(0.9, 0.2),
          AnchorPoint(0.9, 0.8),
          AnchorPoint(0.1, 0.8),
          AnchorPoint(0.5, 0.2),
          AnchorPoint(0.5, 0.8),
        ],
        leftToMidDistanceM: 10,
        midToRightDistanceM: 10,
        runwayWidthM: 1.22,
      ),
    ),
  ],
);

void main() {
  test('local adapter forwards long-jump kind and per-camera calibration', () async {
    final platform = FakeLocalPlatform();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final receivedFuture = adapter.analyze(calibratedLongJumpRequest()).toList();
    await Future<void>.delayed(Duration.zero);
    final nativeRequest = platform.request!;
    expect(nativeRequest.analysisKind, 'long_jump');
    final calibration = nativeRequest.videos.single.calibration!;
    expect(calibration.imagePointsNormalized, isTrue);
    expect(calibration.distanceM, 20);
    expect(calibration.startLine, hasLength(2));
    expect(calibration.startLine![0].x, 0.1);
    expect(calibration.startLine![0].y, 0.2);
    expect(calibration.startLine![1].x, 0.1);
    expect(calibration.startLine![1].y, 0.8);
    expect(calibration.homographyImagePoints, hasLength(6));
    expect(calibration.homographyWorldPointsM![4].x, 10);
    expect(calibration.roiX, [0.1, 0.9]);
    expect(calibration.roiY, [0.2, 0.8]);
    expect(nativeRequest.kinematicsPolicy.laneWidthM, 1.22);

    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.completed,
        status: LocalAnalysisEventStatus.completed,
        sequence: 1,
        bundlePath: '/results/calibrated',
      ),
    );
    await platform.events.close();
    await receivedFuture;
    await adapter.dispose();
  });

  test('local adapter sends paths and maps completion bundle without video bytes', () async {
    final platform = FakeLocalPlatform();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final receivedFuture = adapter.analyze(request()).toList();
    await Future<void>.delayed(Duration.zero);
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.pose2d,
        status: LocalAnalysisEventStatus.started,
        sequence: 2,
      ),
    );
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.completed,
        status: LocalAnalysisEventStatus.completed,
        sequence: 6,
        bundlePath: '/results/run-id',
      ),
    );
    await platform.events.close();
    final received = await receivedFuture;

    expect(platform.request!.requestId, '11111111-1111-4111-8111-111111111111');
    expect(platform.request!.includeOverlays, isTrue);
    expect(platform.request!.videos.single.path, '/tmp/input.mov');
    expect(received.map((event) => event.stage), [AnalysisStage.pose2d, AnalysisStage.completed]);
    expect(received.last.bundlePath, '/results/run-id');

    await adapter.cancel();
    await adapter.dispose();
    expect(platform.cancelCalls, 1);
    expect(platform.disposeCalls, 1);
  });

  test('local adapter preserves typed native failures', () async {
    final platform = FakeLocalPlatform();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final terminal = expectLater(
      adapter.analyze(request()),
      emits(
        isA<AnalysisEvent>()
            .having((event) => event.stage, 'stage', AnalysisStage.failed)
            .having((event) => event.errorCode, 'errorCode', 'insufficient_storage')
            .having((event) => event.retriable, 'retriable', isTrue),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.failed,
        status: LocalAnalysisEventStatus.failed,
        sequence: 4,
        failure: LocalAnalysisFailure(
          code: 'insufficient_storage',
          message: 'Not enough free space',
          retriable: true,
        ),
      ),
    );
    await platform.events.close();

    await terminal;
    await adapter.dispose();
  });

  test('local adapter syncs a completed bundle before exposing runSessionId', () async {
    final platform = FakeLocalPlatform();
    final synchronizer = FakeLocalResultSynchronizer();
    final cleaner = FakeLocalAnalysisArtifactCleaner();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      synchronizer: synchronizer,
      artifactCleaner: cleaner,
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final receivedFuture = adapter.analyze(request()).toList();
    await Future<void>.delayed(Duration.zero);
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.completed,
        status: LocalAnalysisEventStatus.completed,
        sequence: 6,
        bundlePath: '/results/run-id',
      ),
    );
    await platform.events.close();
    final received = await receivedFuture;

    expect(received.map((event) => event.stage), [
      AnalysisStage.sync,
      AnalysisStage.sync,
      AnalysisStage.sync,
      AnalysisStage.completed,
    ]);
    expect(received[1].progress, 0.25);
    expect(received[2].progress, 1.0);
    expect(received.last.runSessionId, 'session-local');
    expect(received.last.bundlePath, '/results/run-id');
    expect(synchronizer.bundlePath, '/results/run-id');
    expect(cleaner.bundlePath, '/results/run-id');
    expect(cleaner.inputVideoPaths, ['/tmp/input.mov']);

    await adapter.dispose();
  });

  test('local adapter cancels and reports the stage after native inactivity', () async {
    final platform = FakeLocalPlatform();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      nativeInactivityTimeout: const Duration(milliseconds: 20),
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final receivedFuture = adapter.analyze(request()).toList();
    await Future<void>.delayed(Duration.zero);
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.pose2d,
        status: LocalAnalysisEventStatus.started,
        sequence: 2,
      ),
    );
    final received = await receivedFuture;

    expect(received.map((event) => event.stage), [AnalysisStage.pose2d, AnalysisStage.failed]);
    expect(received.last.errorCode, 'local_no_progress_timeout');
    expect(received.last.retriable, isTrue);
    expect(received.last.message, contains('pose2d'));
    expect(platform.cancelCalls, 1);

    await adapter.dispose();
  });

  test('local adapter reports sync timeout and keeps the completed bundle', () async {
    final platform = FakeLocalPlatform();
    final synchronizer = HangingLocalResultSynchronizer();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      synchronizer: synchronizer,
      syncTimeout: const Duration(milliseconds: 20),
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final receivedFuture = adapter.analyze(request()).toList();
    await Future<void>.delayed(Duration.zero);
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.completed,
        status: LocalAnalysisEventStatus.completed,
        sequence: 6,
        bundlePath: '/results/run-id',
      ),
    );
    await platform.events.close();
    final received = await receivedFuture;

    expect(received.map((event) => event.stage), [AnalysisStage.sync, AnalysisStage.failed]);
    expect(received.last.errorCode, 'sync_timeout');
    expect(received.last.retriable, isTrue);
    expect(received.last.bundlePath, '/results/run-id');
    expect(received.last.message, contains('同步'));

    await adapter.dispose();
  });

  test('sync retry does not invoke native analysis a second time', () async {
    final platform = FakeLocalPlatform();
    final synchronizer = FlakyLocalResultSynchronizer();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      synchronizer: synchronizer,
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final firstRun = adapter.analyze(request()).toList();
    await Future<void>.delayed(Duration.zero);
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.completed,
        status: LocalAnalysisEventStatus.completed,
        sequence: 6,
        bundlePath: '/results/run-id',
      ),
    );
    await platform.events.close();
    final failed = await firstRun;
    expect(failed.last.errorCode, 'sync_failed');

    final retried = await adapter.retrySync(request(), '/results/run-id').toList();

    expect(synchronizer.calls, 2);
    expect(platform.request, isNotNull);
    expect(retried.map((event) => event.stage), [AnalysisStage.sync, AnalysisStage.completed]);
    await adapter.dispose();
  });

  test('pending sync survives failure and is cleared only after success', () async {
    final platform = FakeLocalPlatform();
    final store = MemoryLocalSyncJobStore();
    final synchronizer = FlakyLocalResultSynchronizer();
    final adapter = LocalAnalysisAdapter(
      analysis: RunnerAnalysis(platform: platform),
      synchronizer: synchronizer,
      syncJobStore: store,
      requestIdFactory: () => '11111111-1111-4111-8111-111111111111',
    );

    final firstRun = adapter.analyze(request()).toList();
    await Future<void>.delayed(Duration.zero);
    platform.events.add(
      const LocalAnalysisEvent(
        stage: LocalAnalysisStage.completed,
        status: LocalAnalysisEventStatus.completed,
        sequence: 6,
        bundlePath: '/results/run-id',
      ),
    );
    await platform.events.close();
    expect((await firstRun).last.errorCode, 'sync_failed');
    expect((await adapter.pendingSync())?.bundlePath, '/results/run-id');

    final pending = (await adapter.pendingSync())!;
    expect(
      (await adapter.retrySync(pending.request, pending.bundlePath).toList()).last.stage,
      AnalysisStage.completed,
    );
    expect(await adapter.pendingSync(), isNull);
    await adapter.dispose();
  });
}
