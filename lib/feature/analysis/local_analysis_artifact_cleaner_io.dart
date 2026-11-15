import 'dart:io';

import 'package:frontend/feature/analysis/local_analysis_artifact_cleaner.dart';
import 'package:path_provider/path_provider.dart';

typedef ApplicationSupportDirectoryProvider = Future<Directory> Function();

LocalAnalysisArtifactCleaner createPlatformLocalAnalysisArtifactCleaner() =>
    IoLocalAnalysisArtifactCleaner();

class IoLocalAnalysisArtifactCleaner implements LocalAnalysisArtifactCleaner {
  IoLocalAnalysisArtifactCleaner({ApplicationSupportDirectoryProvider? applicationSupportDirectory})
    : _applicationSupportDirectory = applicationSupportDirectory ?? getApplicationSupportDirectory;

  final ApplicationSupportDirectoryProvider _applicationSupportDirectory;

  @override
  Future<void> removeSynchronizedArtifacts({
    required String bundlePath,
    required List<String> inputVideoPaths,
  }) async {
    final applicationSupport = await _applicationSupportDirectory();
    final resultRoot = Directory(
      '${applicationSupport.path}${Platform.pathSeparator}RunnerAnalysisResults',
    );
    final inputRoot = Directory(
      '${applicationSupport.path}${Platform.pathSeparator}LocalAnalysisInputs',
    );

    await _removeDirectoryInside(bundlePath, resultRoot);
    for (final path in inputVideoPaths) {
      await _removeFileInside(path, inputRoot);
    }
  }
}

Future<void> _removeDirectoryInside(String path, Directory root) async {
  final directory = Directory(path).absolute;
  if (!_isInside(directory.path, root.absolute.path)) return;
  try {
    if (await directory.exists()) await directory.delete(recursive: true);
  } on FileSystemException {
    // Cleanup is best-effort after the backend has already accepted the run.
  }
}

Future<void> _removeFileInside(String path, Directory root) async {
  final file = File(path).absolute;
  if (!_isInside(file.path, root.absolute.path)) return;
  try {
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // A later user-initiated cache cleanup can retry this file.
  }
}

bool _isInside(String candidate, String root) {
  final prefix = root.endsWith(Platform.pathSeparator) ? root : '$root${Platform.pathSeparator}';
  return candidate.startsWith(prefix);
}
