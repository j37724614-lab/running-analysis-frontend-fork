import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/entities/local_analysis_run_ref.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/analysis/backend_local_result_synchronizer.dart';

class _FlakyUploadBackend extends FakeBackendRepo {
  var createCalls = 0;
  var uploadCalls = 0;

  @override
  Future<LocalAnalysisRunRef> createLocalAnalysisRun({
    required String requestId,
    required String runnerId,
    required DateTime date,
    required int cameraCount,
    required int fps,
    required bool isLongJump,
    required String note,
    String? comparisonGroupId,
    String runningDirection = RunningDirection.auto,
  }) async {
    createCalls++;
    return const LocalAnalysisRunRef(runSessionId: 'local-session-1', analysisRunId: 'local-run-1');
  }

  @override
  Future<void> uploadLocalAnalysisBundle({
    required String analysisRunId,
    required String bundlePath,
    required String idempotencyKey,
    required List<String> inputVideoPaths,
    LocalUploadProgress? onProgress,
  }) async {
    uploadCalls++;
    if (uploadCalls == 1) throw StateError('temporary network failure');
  }
}

AnalysisRequest _request() => AnalysisRequest(
  requestId: '11111111-1111-4111-8111-111111111111',
  runnerId: 'runner-1',
  date: DateTime(2026, 10, 20),
  cameraCount: 1,
  fps: 60,
  videos: [
    AnalysisVideoInput(
      cameraIndex: 0,
      fps: 60,
      rotationDegrees: 0,
      frameWidth: 1920,
      frameHeight: 1080,
      path: '/tmp/live.mov',
      file: UploadVideoFile(bytes: Uint8List(0), filename: 'live.mov', mimeType: 'video/quicktime'),
    ),
  ],
);

void main() {
  test('sync retry reuses the RunSession created for the same request', () async {
    final backend = _FlakyUploadBackend();
    final synchronizer = BackendLocalResultSynchronizer(backend: backend);

    await expectLater(synchronizer.sync(_request(), '/tmp/bundle'), throwsA(isA<StateError>()));
    final result = await synchronizer.sync(_request(), '/tmp/bundle');

    expect(result.runSessionId, 'local-session-1');
    expect(backend.createCalls, 1);
    expect(backend.uploadCalls, 2);
  });
}
