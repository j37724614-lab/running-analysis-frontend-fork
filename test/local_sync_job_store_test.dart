import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/analysis/local_sync_job_store.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pending Local sync job round-trips request paths and calibration', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesLocalSyncJobStore();
    final request = AnalysisRequest(
      requestId: '11111111-1111-4111-8111-111111111111',
      runnerId: 'runner-1',
      date: DateTime.utc(2026, 10, 20),
      cameraCount: 1,
      fps: 60,
      isLongJump: true,
      videos: const [
        AnalysisVideoInput(
          cameraIndex: 0,
          fps: 60,
          rotationDegrees: 90,
          frameWidth: 1920,
          frameHeight: 1080,
          path: '/documents/live.mov',
          anchors: AnchorResult(
            points: [
              AnchorPoint(0.1, 0.2),
              AnchorPoint(0.9, 0.2),
              AnchorPoint(0.9, 0.8),
              AnchorPoint(0.1, 0.8),
            ],
            leftToMidDistanceM: 10,
            midToRightDistanceM: 10,
            runwayWidthM: 1.22,
          ),
        ),
      ],
    );

    await store.save(PendingLocalSyncJob(request: request, bundlePath: '/results/bundle'));
    final restored = (await store.load())!;

    expect(restored.bundlePath, '/results/bundle');
    expect(restored.request.requestId, request.requestId);
    expect(restored.request.videos.single.path, '/documents/live.mov');
    expect(restored.request.videos.single.anchors!.runwayWidthM, 1.22);

    await store.clear(request.requestId!);
    expect(await store.load(), isNull);
  });
}
