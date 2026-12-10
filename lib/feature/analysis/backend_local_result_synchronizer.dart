import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/entities/local_analysis_run_ref.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/analysis/local_analysis_adapter.dart';

class BackendLocalResultSynchronizer implements LocalResultSynchronizer {
  BackendLocalResultSynchronizer({required this.backend});

  final BackendInterface backend;
  final Map<String, Future<LocalAnalysisRunRef>> _runsByRequestId = {};

  @override
  Future<LocalSyncResult> sync(
    AnalysisRequest request,
    String bundlePath, {
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    final requestId = request.requestId!;
    final runFuture = _runsByRequestId.putIfAbsent(
      requestId,
      () => backend.createLocalAnalysisRun(
        requestId: requestId,
        runnerId: request.runnerId,
        date: request.date,
        cameraCount: request.cameraCount,
        fps: request.fps,
        isLongJump: request.isLongJump,
        note: request.note,
        comparisonGroupId: request.comparisonGroupId,
        runningDirection: request.runningDirection,
      ),
    );
    late final LocalAnalysisRunRef run;
    try {
      run = await runFuture;
    } catch (_) {
      if (identical(_runsByRequestId[requestId], runFuture)) {
        _runsByRequestId.remove(requestId);
      }
      rethrow;
    }
    await backend.uploadLocalAnalysisBundle(
      analysisRunId: run.analysisRunId,
      bundlePath: bundlePath,
      idempotencyKey: requestId,
      inputVideoPaths: [for (final video in request.videos) video.path!],
      onProgress: onProgress,
    );
    return LocalSyncResult(runSessionId: run.runSessionId, analysisRunId: run.analysisRunId);
  }

  @override
  Future<void> cancel() => backend.cancelLocalAnalysisUpload();
}
