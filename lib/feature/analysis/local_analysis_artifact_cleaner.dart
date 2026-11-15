import 'package:frontend/feature/analysis/local_analysis_artifact_cleaner_stub.dart'
    if (dart.library.io) 'package:frontend/feature/analysis/local_analysis_artifact_cleaner_io.dart'
    as platform;

abstract interface class LocalAnalysisArtifactCleaner {
  Future<void> removeSynchronizedArtifacts({
    required String bundlePath,
    required List<String> inputVideoPaths,
  });
}

LocalAnalysisArtifactCleaner createLocalAnalysisArtifactCleaner() =>
    platform.createPlatformLocalAnalysisArtifactCleaner();
