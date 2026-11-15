import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/analysis/local_analysis_artifact_cleaner_io.dart';

void main() {
  test('removes only synchronized artifacts owned by the app', () async {
    final support = await Directory.systemTemp.createTemp('analysis-cleaner-support-');
    final external = await Directory.systemTemp.createTemp('analysis-cleaner-external-');
    addTearDown(() async {
      if (await support.exists()) await support.delete(recursive: true);
      if (await external.exists()) await external.delete(recursive: true);
    });

    final bundle = Directory('${support.path}/RunnerAnalysisResults/run-1');
    final stagedVideo = File('${support.path}/LocalAnalysisInputs/input.mov');
    final externalVideo = File('${external.path}/keep.mov');
    await bundle.create(recursive: true);
    await File('${bundle.path}/manifest.json').writeAsString('{}');
    await stagedVideo.create(recursive: true);
    await externalVideo.writeAsString('keep');

    final cleaner = IoLocalAnalysisArtifactCleaner(
      applicationSupportDirectory: () async => support,
    );
    await cleaner.removeSynchronizedArtifacts(
      bundlePath: bundle.path,
      inputVideoPaths: [stagedVideo.path, externalVideo.path],
    );

    expect(await bundle.exists(), isFalse);
    expect(await stagedVideo.exists(), isFalse);
    expect(await externalVideo.exists(), isTrue);
  });
}
