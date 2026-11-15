import 'package:frontend/feature/analysis/local_analysis_artifact_cleaner.dart';

LocalAnalysisArtifactCleaner createPlatformLocalAnalysisArtifactCleaner() =>
    UnsupportedLocalAnalysisArtifactCleaner();

class UnsupportedLocalAnalysisArtifactCleaner implements LocalAnalysisArtifactCleaner {
  @override
  Future<void> removeSynchronizedArtifacts({
    required String bundlePath,
    required List<String> inputVideoPaths,
  }) async {}
}
